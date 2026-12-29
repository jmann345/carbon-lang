#!/usr/bin/env python3
"""Compare Carbon civil time with the original CCTZ in Abseil 20260107.1."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import hashlib
import os
import shutil
import subprocess
import tempfile
from datetime import date, timedelta
from itertools import zip_longest
from pathlib import Path

ROOT = Path(__file__).resolve().parent

# January 1, 1970 was Thursday. The neighboring Thursdays are a week
# away, and midnight is aligned with every unit's epoch.
EPOCH = b"1970 1 1 0 0 0 0 3\n"
ANSWER = (
    b"1970-01-01T00:00:00 Thursday 1 1969-12-25 1970-01-08 "
    b"1970 0 0 1970-01 0 0 1970-01-01 0 0 1970-01-01T00 0 0 "
    b"1970-01-01T00:00 0 0 1970-01-01T00:00:00 0 0\n"
)


def cycle():
    # Cover every day once, including the century boundaries 1900, 2000
    # and 2100. Vary the step independently of the weekday.
    first = date(1800, 1, 1)
    days = (date(2200, 1, 1) - first).days
    steps = (-days, -1, 0, 1, days)
    for start in range(0, days, 4096):
        rows = []
        for i in range(start, min(start + 4096, days)):
            d = first + timedelta(days=i)
            rows.append(
                f"{d.year} {d.month} {d.day} 23 59 59 "
                f"{steps[i % len(steps)]} {i // 7 % 7}\n"
            )
        yield f"day {start} of cycle", "".join(rows).encode("ascii")


def compare(programs, case, data, status=0, expected=None, prefix=()):
    for binary in programs:
        label = f"{binary.name} on {case}"
        result = subprocess.run(
            [*prefix, binary], input=data, stdout=subprocess.PIPE, timeout=180
        )
        if result.returncode != status:
            raise ValueError(
                f"{label} exited {result.returncode}, expected {status}"
            )
        if expected is None:
            # The original runs first on valid input.
            expected = result.stdout
            if expected.count(b"\n") != data.count(b"\n"):
                raise ValueError(f"{label} returned the wrong row count")
        elif result.stdout != expected:
            for row, want, got in zip_longest(
                data.splitlines(),
                expected.splitlines(keepends=True),
                result.stdout.splitlines(keepends=True),
            ):
                if want != got:
                    raise ValueError(
                        f"{label} differs for {row!r}\n"
                        f"expected {want!r}\nreceived {got!r}"
                    )
    return expected


def examples(programs, prefix=()):
    compare(programs, "epoch", EPOCH, expected=ANSWER, prefix=prefix)
    # Last second before an epoch displaced by five Gregorian cycles.
    end = (
        b"-31-12-31T23:59:59 Wednesday 365 -31-12-24 -30-01-07 "
        b"-30 -2000 1 -30-01 -24000 1 -30-01-01 -730485 1 "
        b"-30-01-01T00 -17531640 1 -30-01-01T00:00 -1051898400 1 "
        b"-30-01-01T00:00:00 -63113904000 1\n"
    )
    compare(
        programs,
        "opposite carries, two records without LF",
        b"-30 1 1 -1 60 -1 1 2\t-31 12 31 23 60 -1 1 2",
        expected=end * 2,
        prefix=prefix,
    )
    # The first four alignments discard a minute. The last two retain it.
    minute = (
        b"1970-01-01T00:01:00 Thursday 1 1969-12-26 1970-01-02 "
        b"1970 0 -1 1970-01 0 -1 1970-01-01 0 -1 1970-01-01T00 0 -1 "
        b"1970-01-01T00:01 1 0 1970-01-01T00:01:00 60 0\n"
    )
    for tail, status in ((b"", 0), (b"x", 2)):
        compare(
            programs,
            f"final weekday suffix {tail!r}",
            b"1970 1 1 0 -1 120 0 4" + tail,
            status=status,
            expected=minute,
            prefix=prefix,
        )
    rows = [
        line
        for line in (ROOT / "civil_inputs.txt").read_bytes().splitlines()
        if line and not line.startswith(b"#")
    ]
    if len(rows) != 16:
        raise ValueError("Expected all 16 boundary examples.")
    output = compare(
        programs, "normalization", b"\n".join(rows) + b"\n", prefix=prefix
    )
    compare(
        programs,
        "reverse order",
        b"\n".join(reversed(rows)) + b"\n",
        expected=b"".join(reversed(output.splitlines(keepends=True))),
        prefix=prefix,
    )
    # Invalid input must leave the last complete row intact.
    for bad in (
        b"2000 2 29 12",
        b"2000 2 29 12 0 0 0 7\n",
        b"2000 2 29 12 0 0 0 -1\n",
        b"1000001 1 1 0 0 0 0 0\n",
        b"2000 1 1 0 0 0 -1000001 0\n",
        b"2000 2 x 12 0 0 0 1\n",
    ):
        compare(
            programs,
            repr(bad),
            EPOCH + bad,
            status=2,
            expected=ANSWER,
            prefix=prefix,
        )


def build(carbon, abseil, directory):
    def run(*args):
        subprocess.run([carbon, *args], cwd=ROOT, check=True, timeout=180)

    original = directory / "original"
    run(
        "clang",
        "--",
        "--driver-mode=g++",
        "-std=c++17",
        "-O2",
        f"-I{abseil}",
        "civil_reference.cpp",
        abseil / "absl/time/internal/cctz/src/civil_time_detail.cc",
        "-o",
        original,
    )
    programs = [original]
    for mode in ("default", "none", "speed"):
        flags = [] if mode == "default" else [f"--optimize={mode}"]
        objects = []
        units = ("civil.carbon", "main.carbon")
        for unit in units:
            obj = directory / f"{unit}.o"
            run(
                "compile",
                "--verify-llvm-ir",
                f"--clang-arg=-I{ROOT}",
                *flags,
                f"--output={obj}",
                "--output-last-input-only",
                *(other for other in units if other != unit),
                unit,
            )
            objects.append(obj)
        binary = directory / mode
        run("link", f"--output={binary}", *objects)
        programs.append(binary)
    return programs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--carbon", default="carbon", help="Carbon driver")
    parser.add_argument(
        "--abseil", type=Path, required=True, help="Abseil 20260107.1 root"
    )
    parser.add_argument(
        "--memcheck",
        action="store_true",
        help="Also run the boundary and invalid inputs under Valgrind",
    )
    args = parser.parse_args()
    driver = shutil.which(args.carbon)
    if not driver:
        parser.error("Supply --carbon or put carbon on PATH.")
    if args.memcheck and not shutil.which("valgrind"):
        parser.error("--memcheck needs valgrind on PATH")
    abseil = args.abseil.resolve()
    manifest = (ROOT / "civil.sha256").read_text(encoding="ascii")
    entries = [
        line
        for line in manifest.splitlines()
        if line and not line.startswith("#")
    ]
    if len(entries) != 8:
        parser.error("Expected all eight Abseil files.")
    for line in entries:
        digest, name = line.split()
        path = abseil / name
        if (
            not path.is_file()
            or hashlib.sha256(path.read_bytes()).hexdigest() != digest
        ):
            parser.error(f"Expected Abseil 20260107.1 at {path}")

    os.environ.update(LC_ALL="C", DEBUGINFOD_URLS="")
    with tempfile.TemporaryDirectory(prefix="civil-time-") as temp:
        programs = build(Path(driver).absolute(), abseil, Path(temp))
        examples(programs)
        count = 0
        for case, data in cycle():
            compare(programs, case, data)
            count += data.count(b"\n")
        print(f"default, none and speed matched examples and {count} days")
        if args.memcheck:
            examples(
                programs,
                [
                    "valgrind",
                    "--tool=memcheck",
                    "--quiet",
                    "--leak-check=full",
                    "--track-origins=yes",
                    "--errors-for-leak-kinds=definite,indirect,possible",
                    "--error-exitcode=93",
                ],
            )
            print("Memcheck passed on examples for all four binaries")


if __name__ == "__main__":
    main()
