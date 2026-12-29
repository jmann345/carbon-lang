#!/usr/bin/env python3
"""Compare the indices emitted by the Carbon and C++ Earcut implementations."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import hashlib
import shutil
import subprocess
import tempfile
from pathlib import Path

from geometry_test import check_geometry
from shapes_test import cases

ROOT = Path(__file__).resolve().parent
# The original v2.2.4 header, not a system-wide copy.
HEADER_HASH = "3b838bc3f643d34ced850b6d53b19e2d9abdf6c2c067425b02868d131379b3cc"

# Build the oracle against the supplied header. Give it its own input parser,
# so a parsing mistake in the port doesn't change both programs' answers.
REFERENCE = r"""
#include <cstdint>
#include <iostream>
#include <utility>
#include <vector>

#include <mapbox/earcut.hpp>

int main() {
  int rings;
  while (std::cin >> rings) {
    if (rings < 0) return 2;
    std::vector<std::vector<std::pair<double, double>>> polygon(rings);
    for (auto& ring : polygon) {
      int count;
      if (!(std::cin >> count) || count < 0) return 2;
      ring.resize(count);
      for (auto& vertex : ring) {
        if (!(std::cin >> vertex.first >> vertex.second)) return 2;
      }
    }
    auto indices = mapbox::earcut(polygon);
    std::cout << indices.size();
    for (auto index : indices) std::cout << ' ' << index;
    std::cout << '\n';
  }
  return std::cin.eof() && std::cout.flush() ? 0 : 2;
}
"""


def examples():
    yield "empty", "0"
    yield "empty ring", "1 0"
    yield "single point", "1 1 3 5"
    yield "line", "1 2 2 3 4 5"
    yield "square", "1 4 0 0 1 0 1 1 0 1"
    yield "closed square", "1 5 0 0 1 0 1 1 0 1 0 0"
    yield "collinear", "1 5 0 0 1 0 2 0 3 0 4 0"
    yield "repeated", "1 6 0 0 4 0 4 0 4 4 0 4 0 4"
    yield "repair at a single-point hole", "2 4 4 1 2 2 2 0 2 1 1 3 1"
    yield "split at coincident points", "1 6 4 4 1 3 4 3 0 0 1 3 0 4"
    yield "filter the reverse cut", "2 3 0 3 3 0 1 0 1 4 0"
    yield "sector containment", "2 5 4 5 0 4 0 1 0 4 3 2 1 3 4"
    yield "touching a hole", "2 4 4 3 0 1 0 1 4 0 1 4 0"
    for count in (2, 3, 5, 17, 39, 40, 41, 100):
        ring = [(0, 0), (count, 0)]
        ring.extend((x, 1 + x % 2) for x in reversed(range(count + 1)))
        for direction in (1, -1):
            points = " ".join(f"{x} {y}" for x, y in ring[::direction])
            yield (
                f"saw {count} direction {direction}",
                f"1 {len(ring)} {points}",
            )


def polygons(shapes):
    yield from examples()
    for label, rings in shapes:
        fields = [str(len(rings))]
        for ring in rings:
            fields.append(str(len(ring)))
            fields.extend(str(value) for point in ring for value in point)
        yield label, " ".join(fields)


def run(command, data=None):
    return subprocess.run(
        command,
        cwd=ROOT,
        input=data,
        stdout=subprocess.PIPE,
        check=True,
        timeout=180,
    ).stdout


def compare(label, names, expected, result):
    lines = result.splitlines()
    if len(lines) != len(names):
        raise ValueError(
            f"{label} returned {len(lines)} rows for {len(names)} polygons"
        )
    for name, want, got in zip(names, expected, lines, strict=True):
        if want != got:
            a, b = want.split(), got.split()
            i = next(
                (i for i in range(min(len(a), len(b))) if a[i] != b[i]),
                min(len(a), len(b)),
            )
            raise ValueError(
                f"{label} differs on {name} at field {i}. "
                f"C++ {a[i : i + 4]}, Carbon {b[i : i + 4]}"
            )
    count = sum(int(row.split()[0]) // 3 for row in lines)
    print(f"{label} matched {len(names)} polygons and {count} triangles")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--carbon", default="carbon", help="Path to the Carbon driver"
    )
    parser.add_argument(
        "--include",
        type=Path,
        required=True,
        help="Mapbox earcut.hpp v2.2.4 include directory",
    )
    parser.add_argument(
        "--memcheck",
        action="store_true",
        help="Run the oracle and the Carbon binaries under Valgrind Memcheck",
    )
    args = parser.parse_args()
    prefix = []
    if args.memcheck:
        if not shutil.which("valgrind"):
            parser.error("--memcheck needs valgrind on PATH")
        prefix = [
            "valgrind",
            "--tool=memcheck",
            "--leak-check=full",
            "--track-origins=yes",
            "--errors-for-leak-kinds=definite,indirect,possible",
            "--error-exitcode=93",
        ]
    driver = shutil.which(args.carbon)
    if not driver:
        parser.error("Supply --carbon or put carbon on PATH.")
    carbon = Path(driver).absolute()
    include = args.include.resolve()
    header = include / "mapbox/earcut.hpp"
    if (
        not header.is_file()
        or hashlib.sha256(header.read_bytes()).hexdigest() != HEADER_HASH
    ):
        parser.error(f"Expected the unmodified v2.2.4 header at {header}")

    shapes = list(cases())
    names, lines = zip(*polygons(shapes), strict=True)
    data = ("\n".join(lines) + "\n").encode("ascii")
    with tempfile.TemporaryDirectory(prefix="earcut-") as temp:
        build = Path(temp)
        cpp = build / "original"
        run(
            [
                carbon,
                "clang",
                "--",
                "--driver-mode=g++",
                "-std=c++17",
                "-O2",
                "-ffp-contract=off",
                f"-I{include}",
                "-x",
                "c++",
                "-",
                "-o",
                cpp,
            ],
            REFERENCE.encode("ascii"),
        )
        expected = run([*prefix, cpp], data).splitlines()
        if (
            len(expected) != len(names)
            or expected[names.index("square")] != b"6 2 3 0 0 1 2"
        ):
            raise ValueError(
                "The reference failed its row count or unit square check"
            )

        for mode in ("default", "none", "speed"):
            binary = build / mode
            flags = [] if mode == "default" else [f"--optimize={mode}"]
            objects = []
            units = ("earcut.carbon", "main.carbon")
            for unit in units:
                obj = build / f"{unit}.o"
                run(
                    [
                        carbon,
                        "compile",
                        "--verify-llvm-ir",
                        f"--clang-arg=-I{ROOT}",
                        *flags,
                        f"--output={obj}",
                        "--output-last-input-only",
                        *(other for other in units if other != unit),
                        unit,
                    ]
                )
                objects.append(obj)
            run([carbon, "link", f"--output={binary}", *objects])
            result = run([*prefix, binary], data)
            compare(mode, names, expected, result)
            check_geometry(shapes, result.splitlines()[-len(shapes) :])

            # Mapbox issue135 leaves an unfinished ring after the split pass.
            # A short record fails in the reader. Neither may print indices.
            for row in (
                b"2 4 1 2 2 2 1 2 1 1 4 4 1 5 1 3 2 4 2",
                b"1 3 1 2 0 0 3",
            ):
                rejected = subprocess.run(
                    [*prefix, binary],
                    input=row,
                    stdout=subprocess.PIPE,
                    timeout=60,
                )
                if rejected.returncode != 2 or rejected.stdout:
                    raise ValueError(f"{mode} accepted unsupported row {row!r}")


if __name__ == "__main__":
    main()
