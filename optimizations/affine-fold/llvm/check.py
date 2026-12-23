"""Verify a loop pass in isolation and execute its output after LLVM cleanup."""

import ctypes
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
OPT = os.getenv("OPT", "opt")
CLANG = os.getenv("CLANG", "clang")


def verify_ir(plugin, pass_name, ir, cases, reject):
    if not __debug__:
        raise SystemExit("Run without -O so assertions are enabled.")

    def opt(extra):
        pipeline = f"function(loop-simplify,lcssa{extra})"
        args = [OPT, f"-load-pass-plugin={plugin}", f"-passes={pipeline}", "-verify-each", "-S"]
        return subprocess.check_output(args, input=ir, text=True)

    def functions(text):
        return dict(re.findall(r"^define i32 @(\w+)\(.*?\{\n(.*?)^\}", text, re.M | re.S))

    # Check the plugin alone before stock cleanup can simplify a negative case.
    before = functions(opt(""))
    after = functions(opt(f",loop({pass_name})"))
    assert before.keys() == after.keys() == cases.keys() | reject.keys()
    for name in before:
        assert (after[name] != before[name]) == (name in cases), name

    optimized = opt(f",loop({pass_name},loop-deletion),simplifycfg,instcombine")
    final = functions(optimized)
    for name in cases:
        assert "br " not in final[name], name
    return after, optimized


def verify_native(optimized, cases, reject, expected):
    checks = 0
    with TemporaryDirectory() as tmp:
        so = Path(tmp) / "cases.so"
        subprocess.run([CLANG, "-x", "ir", "-shared", "-fPIC", "-Wno-override-module",
                        "-o", so, "-"], input=optimized, text=True, check=True)
        lib = ctypes.CDLL(str(so))
        for name, case in cases.items():
            fn = getattr(lib, name)
            fn.argtypes = [ctypes.c_uint32]
            fn.restype = ctypes.c_uint32
            w = case[0]
            starts = range(1 << w) if w <= 9 else (0, 1, 2**31, 2**32-1)
            for x in starts:
                y = expected(x, *case)
                assert fn(x) == y, (name, x, y)
                checks += 1
    print(f"{len(cases)} loops folded, {len(reject)} left unchanged, {checks} native results checked.")
