// Fold x = A*x + B*i + C over a constant number of iterations.
// Coefficients and values use the accumulator's modular arithmetic.
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/MemorySSA.h"
#include "llvm/Analysis/ScalarEvolutionExpressions.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Plugins/PassPlugin.h"
#include "llvm/Transforms/Scalar/LoopPassManager.h"
#include <optional>
#include <utility>

using namespace llvm;

namespace {

struct Law {
  APInt A, B, C;
};

// U runs first for N iterations. V sees U's result and index i+N.
static Law join(const Law &U, const Law &V, const APInt &N) {
  return {V.A * U.A, V.A * U.B + V.B, V.A * U.C + V.B * N + V.C};
}

static Law power(const Law &Step, const APInt &Backedges) {
  // K is positive and exact, even for a full turn of the counter.
  APInt K = Backedges.zext(Backedges.getBitWidth() + 1) + 1;
  Law Result = Step;
  APInt Done(Step.A.getBitWidth(), 1);
  // The leading bit represents one step. Read the rest as in Modular.power,
  // keeping the processed length modulo the accumulator's modulus.
  for (unsigned Bit = K.getActiveBits() - 1; Bit > 0; --Bit) {
    Result = join(Result, Result, Done);
    Done += Done;
    if (K[Bit - 1]) {
      Result = join(Result, Step, Done);
      ++Done;
    }
  }
  return Result;
}

// An index with literal initial value and stride is Start + Stride*i
// at iteration i, including when the index wraps. Require the same
// width as X and inspect its update directly.
static std::optional<Law> indexLaw(PHINode &P, BasicBlock *Pre) {
  if (P.getNumIncomingValues() != 2)
    return std::nullopt;
  auto *Start = dyn_cast<ConstantInt>(P.getIncomingValueForBlock(Pre));
  auto *Op =
      dyn_cast<BinaryOperator>(P.getIncomingValueForBlock(P.getParent()));
  if (!Start || !Op)
    return std::nullopt;
  auto Code = Op->getOpcode();
  Value *L = Op->getOperand(0), *R = Op->getOperand(1);
  if (Code == Instruction::Add && R == &P)
    std::swap(L, R);
  auto *Step = dyn_cast<ConstantInt>(R);
  if (L != &P || !Step ||
      (Code != Instruction::Add && Code != Instruction::Sub))
    return std::nullopt;
  APInt Stride = Step->getValue();
  if (Code == Instruction::Sub)
    Stride = -Stride;
  return Law{APInt(Stride.getBitWidth(), 0), Stride, Start->getValue()};
}

struct Reader {
  PHINode &X;
  BasicBlock *Pre;
  unsigned W;
  unsigned Budget = 256;

  std::optional<Law> read(Value *Node) {
    // Count repeated visits to shared subexpressions, too.
    if (!Budget || Node->getType() != X.getType())
      return std::nullopt;
    --Budget;
    APInt Zero(W, 0);
    if (Node == &X)
      return Law{APInt(W, 1), Zero, Zero};
    if (auto *C = dyn_cast<ConstantInt>(Node))
      return Law{Zero, Zero, C->getValue()};
    auto *I = dyn_cast<Instruction>(Node);
    if (!I || I->getParent() != X.getParent())
      return std::nullopt;
    if (auto *P = dyn_cast<PHINode>(I))
      return indexLaw(*P, Pre);
    auto *Op = dyn_cast<BinaryOperator>(I);
    if (!Op)
      return std::nullopt;
    auto Code = Op->getOpcode();
    Value *L = Op->getOperand(0), *R = Op->getOperand(1);
    if (Code == Instruction::Add || Code == Instruction::Sub) {
      auto U = read(L), V = read(R);
      if (!U || !V)
        return std::nullopt;
      if (Code == Instruction::Add)
        return Law{U->A + V->A, U->B + V->B, U->C + V->C};
      return Law{U->A - V->A, U->B - V->B, U->C - V->C};
    }
    if (Code != Instruction::Mul && Code != Instruction::Shl)
      return std::nullopt;
    if (Code == Instruction::Mul && isa<ConstantInt>(L))
      std::swap(L, R);
    auto *Literal = dyn_cast<ConstantInt>(R);
    if (!Literal)
      return std::nullopt;
    APInt Scale = Literal->getValue();
    if (Code == Instruction::Shl) {
      unsigned Shift = Scale.getLimitedValue(W);
      if (Shift >= W)
        return std::nullopt;
      Scale = APInt::getOneBitSet(W, Shift);
    }
    auto U = read(L);
    if (!U)
      return std::nullopt;
    return Law{Scale * U->A, Scale * U->B, Scale * U->C};
  }
};

static bool allowed(const Instruction &I) {
  if (isa<BranchInst>(I))
    return true;
  if (!I.getType()->isIntegerTy() || I.getType()->getIntegerBitWidth() > 256)
    return false;
  auto Code = I.getOpcode();
  return isa<PHINode, ICmpInst>(I) || Code == Instruction::Add ||
         Code == Instruction::Sub || Code == Instruction::Mul ||
         Code == Instruction::Shl;
}

struct AffineFold : PassInfoMixin<AffineFold> {
  PreservedAnalyses run(Loop &L, LoopAnalysisManager &,
                        LoopStandardAnalysisResults &A, LPMUpdater &) {
    if (L.getNumBlocks() != 1)
      return PreservedAnalyses::all();
    BasicBlock *H = L.getHeader(), *Pre = L.getLoopPreheader();
    BasicBlock *Exit = L.getExitBlock();
    if (!Pre || !Exit || Exit->getSinglePredecessor() != H || H->size() > 128 ||
        !all_of(*H, allowed) || !L.isLCSSAForm(A.DT))
      return PreservedAnalyses::all();
    auto *Out = dyn_cast<PHINode>(&Exit->front());
    if (!Out || isa<PHINode>(Out->getNextNode()))
      return PreservedAnalyses::all();
    auto *Next = dyn_cast<BinaryOperator>(Out->getIncomingValue(0));
    if (!Next || Next->getParent() != H || !Next->hasNUses(2))
      return PreservedAnalyses::all();
    for (PHINode &X : H->phis()) {
      if (X.getNumIncomingValues() != 2 ||
          X.getIncomingValueForBlock(H) != Next)
        continue;
      auto Step = Reader{X, Pre, X.getType()->getIntegerBitWidth()}.read(Next);
      if (!Step || !A.SE.hasLoopInvariantBackedgeTakenCount(&L))
        return PreservedAnalyses::all();
      auto *Count = dyn_cast<SCEVConstant>(A.SE.getBackedgeTakenCount(&L));
      if (!Count || Count->getAPInt().getBitWidth() > 256)
        return PreservedAnalyses::all();
      Law Summary = power(*Step, Count->getAPInt());

      // Start at iteration i=0. Use one choice of any undefined input
      // and allow the result and all intermediate products to wrap.
      IRBuilder<> B(Pre->getTerminator());
      Value *Start =
          B.CreateFreeze(X.getIncomingValueForBlock(Pre), "affine.x");
      Value *Product = B.CreateMul(Start, B.getInt(Summary.A), "affine.mul");
      Value *V = B.CreateAdd(Product, B.getInt(Summary.C), "affine.result");
      A.SE.forgetValue(Out);
      A.SE.forgetTopmostLoop(&L);
      Out->setIncomingValue(0, V);
      auto PA = getLoopPassPreservedAnalyses();
      PA.preserve<MemorySSAAnalysis>();
      return PA;
    }
    return PreservedAnalyses::all();
  }
};

static void registerPass(PassBuilder &PB) {
  PB.registerPipelineParsingCallback(
      [](StringRef Name, LoopPassManager &PM,
         ArrayRef<PassBuilder::PipelineElement> Inner) {
        if (Name != "affine-fold" || !Inner.empty())
          return false;
        PM.addPass(AffineFold());
        return true;
      });
  PB.registerLateLoopOptimizationsEPCallback(
      [](LoopPassManager &PM, OptimizationLevel) { PM.addPass(AffineFold()); });
}

} // namespace

extern "C" LLVM_ATTRIBUTE_WEAK PassPluginLibraryInfo llvmGetPassPluginInfo() {
  return {LLVM_PLUGIN_API_VERSION, "AffineFold", LLVM_VERSION_STRING,
          registerPass};
}
