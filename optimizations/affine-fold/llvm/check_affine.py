"""Verify AffineFold on LLVM IR and compare native results to modular iteration."""
import argparse
from itertools import product
from pathlib import Path

from check import HERE, verify_ir, verify_native


def loop(w, a, b, c, k):
    # Separate counter and index PHIs allow the index to wrap many times.
    h = max(8, (k - 1).bit_length())
    arg = "trunc" if w < 32 else "zext"
    out = (f"%result = zext i{w} %next to i32" if w < 32 else
           f"%high = lshr i{w} %next, {w-32}\n  %result = trunc i{w} %high to i32")
    return f"""(i32 %arg) {{
entry:
  %start = {arg} i32 %arg to i{w}
  br label %body
body:
  %i = phi i{h} [ 0, %entry ], [ %inc, %body ]
  %j = phi i{w} [ 0, %entry ], [ %ji, %body ]
  %x = phi i{w} [ %start, %entry ], [ %next, %body ]
  %wx = mul i{w} %x, {a}
  %wj = mul i{w} %j, {b}
  %sum = add i{w} %wx, %wj
  %next = add i{w} %sum, {c}
  %ji = add i{w} %j, 1
  %inc = add i{h} %i, 1
  %again = icmp ne i{h} %inc, {k % (1 << h)}
  br i1 %again, label %body, label %exit
exit:
  {out}
  ret i32 %result
}}"""


def fixtures():
    cases = {f"case_{a}_{b}_{c}_{k}": (2, a, b, c, k)
             for a, b, c, k in product(range(4), range(4), range(4), range(1, 5))}
    cases["index_wrap"] = (7, -3, 5, -12, 256)
    cases["wide_count"] = (5, 2, 0, 5, 2**64)
    cases["wide_value"] = (127, 2**99 + 3, -(2**72), 2**91 - 1, 13)
    bodies = {key: loop(*v) for key, v in cases.items()}

    sample = (5, 3, 2, 1, 5)
    base = loop(*sample)
    cases["flags"] = cases["shift"] = sample
    bodies["flags"] = base.replace("mul i5 %j, 2", "mul nuw nsw i5 2, %j")
    bodies["shift"] = base.replace("mul i5 %j, 2", "shl i5 %j, 1")
    # 3*x + 2*(7 - 3*i) - (4 + 2*i) = 3*x - 8*i + 10.
    cases["two_strides"] = (5, 3, -8, 10, 5)
    bodies["two_strides"] = (
        base.replace("%j = phi i5 [ 0", "%j = phi i5 [ 7")
            .replace("  %x = phi", "  %l = phi i5 [ 4, %entry ], [ %li, %body ]\n  %x = phi")
            .replace("add i5 %sum, 1", "sub i5 %sum, %l")
            .replace("%ji = add i5 %j, 1", "%ji = sub i5 %j, 3\n  %li = add i5 2, %l")
    )
    reject = {
        "nonlinear": base.replace("mul i5 %x, 3", "mul i5 %x, %j"),
        "bad_shift": base.replace("mul i5 %x, 3", "shl i5 %x, 5"),
        "variable_shift": base.replace("mul i5 %x, 3", "shl i5 %x, %j"),
        "cast_index": base.replace("mul i5 %j, 2", "trunc i8 %i to i5"),
        "dynamic_stride": base.replace("add i5 %j, 1", "add i5 %j, %x"),
        "unknown_count": base.replace("entry:", "entry:\n  %trip = trunc i32 %arg to i8")
                             .replace("i8 %inc, 5", "i8 %inc, %trip"),
        "effect": base.replace("  %inc =", "  store volatile i8 %i, ptr @sink\n  %inc ="),
        "old_live": base.replace("  %result = zext i5 %next",
                                 "  %both = xor i5 %x, %next\n  %result = zext i5 %both"),
        "undef": base.replace("mul i5 %x, 3", "mul i5 %x, undef"),
        "poison": base.replace("add i5 %sum, 1", "add i5 %sum, poison"),
        "too_wide": loop(257, 3, 2, 1, 5),
    }
    bodies.update(reject)
    ir = "@sink = global i8 0\n" + "\n".join(f"define i32 @{n}{s}" for n, s in bodies.items())
    return ir, cases, reject


def expected(x, w, a, b, c, k):
    for i in range(k):
        y = (a*x + b*i + c) % (1 << w)
        if not b and y == x:  # The 2^64-trip control reaches a fixed point.
            break
        x = y
    return x >> max(0, w-32)


def main(plugin):
    ir, cases, reject = fixtures()
    after, optimized = verify_ir(plugin, "affine-fold", ir, cases, reject)
    entry = after["flags"].split("br label")[0]
    assert "freeze i5 %start" in entry and "nuw" not in entry and "nsw" not in entry
    verify_native(optimized, cases, reject, expected)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plugin", type=Path, nargs="?", default=HERE / "build" / "AffineFold.so")
    main(parser.parse_args().plugin.resolve())
