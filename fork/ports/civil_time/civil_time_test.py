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
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from io import BytesIO
from itertools import zip_longest
from pathlib import Path
from time import monotonic

ROOT = Path(__file__).resolve().parent

# Compile the reference driver only in the checkout with the pinned CCTZ
# headers and source. The compiler's own build has no such dependency.
REFERENCE = r"""
// Run the original CCTZ implementation independently of the port.
#include <cstdint>
#include <iostream>

#include "absl/time/internal/cctz/include/cctz/civil_time.h"

#if ABSL_LTS_RELEASE_VERSION != 20260107 || ABSL_LTS_RELEASE_PATCH_LEVEL != 1
#error "Use the local 20260107.1 reference"
#endif

namespace civil = absl::time_internal::cctz;

template <typename Unit>
auto Emit(civil::civil_second start, std::int64_t step) -> bool {
  const Unit aligned(start);
  const Unit shifted = aligned + step;
  if (shifted - aligned != step || shifted - step != aligned) {
    return false;
  }
  const int order = (shifted > start) - (shifted < start);
  std::cout << ' ' << shifted << ' ' << (shifted - Unit(1970)) << ' ' << order;
  return true;
}

auto main() -> int {
  while (true) {
    std::cin >> std::ws;
    if (std::cin.eof() && !std::cin.bad()) {
      return std::cout.flush() ? 0 : 3;
    }
    std::int64_t input[8];
    for (auto& field : input) {
      if (!(std::cin >> field) || field < -1000000 || field > 1000000) {
        return 2;
      }
    }
    const auto& [year, month, day, hour, minute, second, step, target] = input;
    if (target < 0 || target > 6) {
      return 2;
    }
    const auto wd = static_cast<civil::weekday>(target);
    const civil::civil_second start(year, month, day, hour, minute, second);
    const civil::civil_day date(start);
    std::cout << start << ' ' << civil::get_weekday(start) << ' '
              << civil::get_yearday(start) << ' '
              << civil::prev_weekday(date, wd) << ' '
              << civil::next_weekday(date, wd);
    if (!Emit<civil::civil_year>(start, step) ||
        !Emit<civil::civil_month>(start, step) ||
        !Emit<civil::civil_day>(start, step) ||
        !Emit<civil::civil_hour>(start, step) ||
        !Emit<civil::civil_minute>(start, step) ||
        !Emit<civil::civil_second>(start, step)) {
      return 3;
    }
    std::cout << '\n';
  }
}
"""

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
    # Use one process per program. Restarting the program in batches hides
    # stack growth in a loop at function entry.
    rows = []
    for i in range(days):
        d = first + timedelta(days=i)
        rows.append(
            f"{d.year} {d.month} {d.day} 23 59 59 "
            f"{steps[i % len(steps)]} {i // 7 % 7}\n"
        )
    return "".join(rows).encode("ascii")


def compare(
    programs, case, data, status=0, expected=None, prefix=(), timeout=180
):
    for binary in programs:
        label = f"{binary.name} on {case}"
        result = subprocess.run(
            [*prefix, binary],
            input=data,
            stdout=subprocess.PIPE,
            timeout=timeout,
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


def check_calendar(data, expected):
    # Check the first five fields independently of both implementations.
    first = date(1800, 1, 1)
    names = "Monday Tuesday Wednesday Thursday Friday Saturday Sunday".split()
    if expected.count(b"\n") != 146_097:
        raise ValueError("Expected 146097 days in the Gregorian cycle")
    rows = zip(BytesIO(data), BytesIO(expected), strict=True)
    for i, (record, row) in enumerate(rows):
        day = first + timedelta(days=i)
        wd = day.weekday()
        target = int(record.split()[-1])
        before = day - timedelta(days=(wd - target) % 7 or 7)
        after = day + timedelta(days=(target - wd) % 7 or 7)
        want = (
            f"{day}T23:59:59 {names[wd]} {day.timetuple().tm_yday} "
            f"{before} {after} "
        ).encode("ascii")
        # Five calendar fields and a triple for each of the six units.
        if not row.startswith(want) or len(row.split()) != 23:
            raise ValueError(
                f"Expected 23 CCTZ fields starting with {want!r}, got {row!r}"
            )


def memcheck_cycle(programs, data, expected, prefix):
    check_calendar(data, expected)

    def check(binary):
        start = monotonic()
        compare(
            [binary],
            "full Gregorian cycle under Memcheck",
            data,
            expected=expected,
            prefix=prefix,
            timeout=40 * 60,
        )
        elapsed = monotonic() - start
        print(
            f"{binary.name} passed Memcheck on 146097 days in {elapsed:.1f}s",
            flush=True,
        )

    # Run one whole cycle per process within the one-hour ports job.
    with ThreadPoolExecutor(max_workers=len(programs)) as pool:
        list(pool.map(check, programs))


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

    reference = directory / "civil_reference.cpp"
    reference.write_bytes(REFERENCE.encode("ascii"))
    original = directory / "original"
    run(
        "clang",
        "--",
        "--driver-mode=g++",
        "-std=c++17",
        "-O2",
        f"-I{abseil}",
        reference,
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
        help="Also run all inputs under Valgrind",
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
        data = cycle()
        expected = compare(programs, "full Gregorian cycle", data)
        count = data.count(b"\n")
        print(f"default, none and speed matched examples and {count} days")
        if args.memcheck:
            prefix = [
                "valgrind",
                "--tool=memcheck",
                "--quiet",
                "--leak-check=full",
                "--track-origins=yes",
                "--errors-for-leak-kinds=definite,indirect,possible",
                "--error-exitcode=93",
            ]
            examples(programs, prefix)
            print(
                "Memcheck passed on examples for all four binaries", flush=True
            )
            memcheck_cycle(programs, data, expected, prefix)


if __name__ == "__main__":
    main()
