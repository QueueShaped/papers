"""Time complete native histories and check all generated values."""

import ctypes as C
import hashlib
import json
from pathlib import Path
import statistics
import time

HERE = Path(__file__).resolve().parent
U32 = C.c_uint32
MASK = 2**32 - 1
TICKS = 8000


def timed_trials(driver, libs, case, starts, want, tape, trials, orders, warmups):
    steps = {}
    for label, lib in libs.items():
        f = getattr(lib, case)
        f.restype, f.argtypes = U32, [U32]
        if [f(x) for x in starts] != want:
            raise ValueError(f"{label}/{case} incorrect around a boundary")
        steps[label] = C.cast(f, C.c_void_p)

    batches, cap, history = tape
    offsets = (U32 * TICKS)(*batches)
    states = (U32 * (TICKS + 1))()
    expected = bytes((U32 * (TICKS + 1))(*history))
    digest = hashlib.sha256((json.dumps(history, separators=(",", ":")) + "\n").encode())
    driver.argtypes = [C.c_void_p, C.POINTER(U32), C.c_size_t, U32, C.POINTER(U32)]
    driver.restype = None
    for i in range(-warmups, trials):
        for label in orders[i % len(orders)]:
            # Poison the output outside the timer to detect missing writes.
            C.memset(states, 0xFF, C.sizeof(states))
            f = steps[label]
            start = time.perf_counter_ns()
            driver(f, offsets, TICKS, cap, states)
            elapsed = time.perf_counter_ns() - start
            if bytes(states) != expected:
                raise ValueError(f"{label}/{case} incorrect history")
            if i >= 0:
                yield i, label, elapsed, digest.hexdigest()


def record(driver, libs, fields, starts, want, tape, trials, writer):
    case = fields[0]
    ns = {label: [] for label in libs}
    pairs = [("stock", "plugin"), ("plugin", "stock")]
    for i, label, elapsed, digest in timed_trials(
        driver, libs, case, starts, want, tape, trials, pairs, 4
    ):
        ns[label].append(elapsed)
        writer.writerow([*fields, TICKS, i, label, elapsed, digest])
    p, q = (statistics.median(ns[label]) / 1000 for label in libs)
    print(f"{case:8} {p:10.2f} {q:10.2f} {p/q:7.2f}x", flush=True)
