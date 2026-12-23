"""Time a chain of native affine updates, checking every state against modular iteration."""
import argparse
import csv
import ctypes
import os
from pathlib import Path
import random

if __package__:
    from .measure import HERE, MASK, TICKS, record
else:
    from measure import HERE, MASK, TICKS, record

SLOTS = 128
LAWS = {
    "indexed": (3, 2, 1),
    "flat": (3, 0, 7),
    "sum": (1, 2, 1),
    "skip": (1664525, 0, 1013904223),
}


def slots(case):
    return 1001 if case == "skip" else SLOTS  # Discard 1000, then draw once.


def oracle(x, a, b, c, k=SLOTS):
    for i in range(k):
        x = (a * x + b * i + c) & MASK
    return x


def workload(law, k=SLOTS):
    rng = random.Random(3109)
    offsets = [rng.getrandbits(32) for _ in range(TICKS)]
    states = [0]
    for offset in offsets:
        states.append(oracle((states[-1] + offset) & MASK, *law, k))
    return offsets, MASK, states


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--trials", type=int, default=60)
    parser.add_argument("--cpu", type=int, required=True, help="an available Linux CPU")
    parser.add_argument("--csv", type=Path, default=HERE / "build" / "local-affine.csv")
    args = parser.parse_args()
    if args.trials < 1:
        parser.error("trials must be positive")
    os.sched_setaffinity(0, {args.cpu})
    driver = ctypes.CDLL(str(HERE / "build" / "driver.so")).replay
    starts = list(range(256)) + [2**31 - 1, 2**31, MASK - 1, MASK]
    print("case       stock/us  plugin/us    ratio")
    with args.csv.open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["case", "a", "b", "c", "slots", "ticks", "trial", "build",
                         "ns", "history_sha256"])
        for case, law in LAWS.items():
            prefix = "skip" if case == "skip" else "affine"
            libs = {label: ctypes.CDLL(str(HERE / "build" / f"{prefix}-{label}.so"))
                    for label in ("stock", "plugin")}
            k = slots(case)
            want = [oracle(x, *law, k) for x in starts]
            record(driver, libs, [case, *law, k], starts, want,
                   workload(law, k), args.trials, writer)


if __name__ == "__main__":
    main()
