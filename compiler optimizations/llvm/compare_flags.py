"""Compare -O3, -Ofast and -O3 -ffast-math with and without AffineFold on Linux."""
import argparse
import ctypes
import json
import os
from pathlib import Path
from statistics import median
import subprocess
from tempfile import TemporaryDirectory

if __package__:
    from .measure import HERE, MASK, TICKS, timed_trials
    from .measure_affine import LAWS, oracle, slots, workload
else:
    from measure import HERE, MASK, TICKS, timed_trials
    from measure_affine import LAWS, oracle, slots, workload

FLAGS = ("-O3", "-Ofast", "-O3 -ffast-math")
BUILDS = ("stock", "plugin")
VARIANTS = [(flags, build) for flags in FLAGS for build in BUILDS]
# Across six rounds every build occupies each position once and every
# ordered pair appears once as neighbors within a round.
ORDERS = [[(i + j) % 6 for j in (0, 1, 5, 2, 4, 3)] for i in range(6)]
CC = os.getenv("CLANG", "clang")
CXX = os.getenv("CXX", "clang++")
NM = os.getenv("LLVM_NM", "llvm-nm")


def build_libraries(directory, source, cmd):
    libraries = {}
    for i, (flags, build) in enumerate(VARIANTS):
        out = directory / f"{source}-{i}.so"
        extra = ["-fpass-plugin=./build/AffineFold.so"] if build == "plugin" else []
        subprocess.run(
            [*cmd, *flags.split(), *extra, "-fPIC", "-shared", source, "-o", out],
            cwd=HERE, check=True,
        )
        libraries[i] = ctypes.CDLL(str(out))
    return libraries


def code_bytes(lib, name):
    """Read exactly the bytes belonging to this native function's ELF symbol."""
    listing = subprocess.check_output(
        [NM, "-D", "-S", "--defined-only", lib._name], text=True
    )
    for line in listing.splitlines():
        fields = line.split()
        if len(fields) == 4 and fields[2:] == ["T", name]:
            size = int(fields[1], 16)
            if size > 0:
                address = ctypes.cast(getattr(lib, name), ctypes.c_void_p)
                return ctypes.string_at(address, size).hex()
    raise ValueError(f"no exported function with a known size for {name}")


def compare(driver, libs, name, law, rounds):
    k = slots(name)
    starts = list(range(256)) + [2**31 - 1, 2**31, MASK - 1, MASK]
    want = [oracle(x, *law, k) for x in starts]
    runs = [
        dict(flags=flags, build=build, code_hex=code_bytes(libs[i], name), ns=[])
        for i, (flags, build) in enumerate(VARIANTS)
    ]
    tape = workload(law, k)
    for _, i, ns, digest in timed_trials(
        driver, libs, name, starts, want, tape, rounds, ORDERS, len(ORDERS)
    ):
        runs[i]["ns"].append(ns)
    for j, flags in enumerate(FLAGS):
        stock, plugin = runs[2 * j:2 * j + 2]
        a, b = [median(r["ns"]) / 1000 for r in (stock, plugin)]
        same = [runs[i]["code_hex"] == runs[2 * j + i]["code_hex"] for i in (0, 1)]
        print(f"{name:8} {flags:16} {a:10.2f} {b:10.2f} {a/b:8.2f}x {same}", flush=True)
    return dict(steps=k, history_sha256=digest, runs=runs)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--cpu", type=int, required=True)
    p.add_argument("--rounds", type=int, default=60, help="a positive multiple of six")
    p.add_argument("--json", type=Path, default=HERE / "build" / "local-flags.json")
    args = p.parse_args()
    if args.rounds <= 0 or args.rounds % len(ORDERS):
        p.error("rounds must be a positive multiple of six")
    os.sched_setaffinity(0, {args.cpu})
    # Keep the C driver fixed, as in the paired trials in affine.csv.
    driver = ctypes.CDLL(str(HERE / "build" / "driver.so")).replay
    report = dict(
        compiler=subprocess.check_output([CC, "--version"], text=True).splitlines()[0],
        target=subprocess.check_output([CC, "-dumpmachine"], text=True).strip(),
        cpu=args.cpu, calls=TICKS, warmups=len(ORDERS), orders=ORDERS, cases={},
    )
    with TemporaryDirectory() as work:
        c = build_libraries(Path(work), "affine.c", [CC])
        cpp = build_libraries(Path(work), "skip.cpp", [CXX, "-std=c++17"])
        print("case     flags              stock/us  plugin/us    ratio   same bytes as -O3?")
        for name, law in LAWS.items():
            libs = cpp if name == "skip" else c
            report["cases"][name] = compare(driver, libs, name, law, args.rounds)
    args.json.write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    main()
