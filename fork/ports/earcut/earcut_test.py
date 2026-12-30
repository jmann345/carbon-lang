#!/usr/bin/env python3
"""Compare the Carbon Earcut reader and triangle indices with C++."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import hashlib
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from time import monotonic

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

# The sixth record would overflow a signed 32-bit vertex index. Reject
# the count without consuming the following polygon. The last pair is short.
INPUT_CASES = b"""0
1 0
4 4 0 0 6 0 6 6 0 6 0 3 1 1 1 2 2 1 1 3.5 4
1 -1
-1
2 1 -3 5 2147483647
1 1 7 11
1 2 8 9 10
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


def stalled_cases():
    yield "issue135", b"2 4 1 2 2 2 1 2 1 1 4 4 1 5 1 3 2 4 2"
    # Reduced from Mapbox's water_huge2 (ISC, see LICENSE.md). The flattened
    # indices are 1069, 3965, 3964, 3966, 3965, 3959, 3960, 3955 and 4001.
    # Starting two points later swaps which half of the split stalls.
    ring = [
        (2151, 2925),
        (2214, 2932),
        (2216, 2944),
        (2221, 2945),
        (2214, 2932),
        (2210, 2929),
        (2217, 2943),
        (2232, 2946),
        (2222, 2947),
    ]
    for name, start in (("first half stalls", 0), ("second half stalls", 2)):
        points = ring[start:] + ring[:start]
        coords = " ".join(f"{x} {y}" for x, y in points)
        yield name, f"1 {len(points)} {coords}".encode("ascii")


# The Git tree of test/fixtures at mapbox/earcut.hpp v2.2.4 (ISC).
# This pins all 47 registrations and geometries.hpp without vendoring them.
FIXTURE_TREE = "4802ff8b1b02347f5e9b0e698a857e851d4878de"


def git_id(kind, data):
    header = f"{kind} {len(data)}\0".encode("ascii")
    return hashlib.sha1(header + data, usedforsecurity=False).digest()


def registered_cases(include):
    directory = include.parent / "test" / "fixtures"
    if not directory.is_dir():
        print("Skipping registered Mapbox fixtures with a header-only input")
        return {}

    paths = sorted([*directory.glob("*.cpp"), directory / "geometries.hpp"])
    if len(paths) != 48 or sum(p.stat().st_size for p in paths) != 302_923:
        raise ValueError(f"Incomplete v2.2.4 fixture set at {directory}")
    sources = {p: p.read_bytes() for p in paths}
    tree = b"".join(
        b"100644 " + p.name.encode("ascii") + b"\0" + git_id("blob", data)
        for p, data in sources.items()
    )
    if git_id("tree", tree).hex() != FIXTURE_TREE:
        raise ValueError(f"Expected unmodified v2.2.4 fixtures at {directory}")

    # convert_tests.js emits one ring per line. Keep the source spelling
    # of each coordinate, including exponents, and all repeated points.
    fixtures = {}
    dimensions = {}
    for path, source in sources.items():
        if path.suffix != ".cpp":
            continue
        declaration = re.search(rb'Fixture<\w+> (\w+)\("\1", (\d+),', source)
        if not declaration or declaration[1].decode("ascii") != path.stem:
            raise ValueError(f"Missing registration for {path.name}")
        rings = [
            line[6:-3].split(b"},{")
            for line in source.splitlines()
            if line.startswith(b"    {{") and line.endswith(b"}},")
        ]
        fields = [str(len(rings)).encode("ascii")]
        for ring in rings:
            fields.append(str(len(ring)).encode("ascii"))
            for point in ring:
                x, y = point.split(b",")
                fields.extend((x, y))
        fixtures[path.stem] = (b" ".join(fields), int(declaration[2]))
        dimensions[path.stem] = (len(rings), sum(map(len, rings)))

    if (
        dimensions["water_huge"] != (193, 5667)
        or dimensions["water_huge2"] != (443, 5488)
        or sum(r for r, _ in dimensions.values()) != 833
        or sum(v for _, v in dimensions.values()) != 23_374
        or sum(t for _, t in fixtures.values()) != 21_452
    ):
        raise ValueError("Wrong dimensions while reading Mapbox fixtures")
    return fixtures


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


def input_reference(carbon, build, prefix):
    reader = build / "input_reference"
    run(
        [
            carbon,
            "clang",
            "--",
            "--driver-mode=g++",
            "-std=c++17",
            "-O2",
            "input_test.cpp",
            "-o",
            reader,
        ]
    )
    expected = run([*prefix, reader], INPUT_CASES)
    rows = expected.splitlines()
    if (
        len(rows) != 9
        or rows[5:7] != [b"-1 0 1 | -3 5", b"1 0 1 | 7 11"]
        or rows[-2:] != [b"-1 0 | 8 9", b"0 |"]
    ):
        raise ValueError(f"Unexpected C++ input reader output {expected!r}")
    return expected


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


def compare_registered(mode, binary, caller, prefix, fixtures, expected):
    # Mapbox publishes indices but no completion flag. The strict driver
    # exits 2 at its first stalled polygon, after printing the complete
    # prefix. Resume at the next record. Rejected rows must also fail to
    # complete in the library and yield exactly the original indices.
    names = list(fixtures)
    rows = [polygon for polygon, _ in fixtures.values()]
    observed = []
    rejected = []
    deadline = monotonic() + 180
    while len(observed) < len(rows):
        result = subprocess.run(
            [*prefix, binary],
            input=b"\n".join(rows[len(observed) :]) + b"\n",
            stdout=subprocess.PIPE,
            timeout=deadline - monotonic(),
        )
        if result.stdout and not result.stdout.endswith(b"\n"):
            raise ValueError(f"{mode} printed a partial fixture row")
        observed.extend(result.stdout.splitlines())
        if result.returncode == 0:
            break
        if result.returncode != 2 or len(observed) >= len(rows):
            raise ValueError(
                f"{mode} exited {result.returncode} after "
                f"{len(observed)} registered polygons"
            )
        rejected.append(len(observed))
        observed.append(b"")

    incomplete = [names[i] for i in rejected]
    print(f"{mode} additional incomplete fixtures: {incomplete}", flush=True)
    if rejected:
        data = b"\n".join(rows[i] for i in rejected) + b"\n"
        partial = run([*prefix, caller], data).splitlines()
        for i, row in zip(rejected, partial, strict=True):
            observed[i] = row
    compare(
        f"{mode} on additional fixtures",
        names,
        expected,
        b"\n".join(observed) + b"\n",
    )
    # Mapbox returns only indices. Pin the driver's additional rejections
    # independently of the comparison with those indices.
    if incomplete != ["issue142", "water"]:
        raise ValueError(
            f"{mode} expected only issue142 and water to stall among "
            f"the additional fixtures, got {incomplete}"
        )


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
            or expected[names.index("empty")] != b"0"
            or expected[names.index("square")] != b"6 2 3 0 0 1 2"
        ):
            raise ValueError(
                "The reference failed its row count, empty or square check"
            )

        stalled_names, stalled_rows = zip(*stalled_cases(), strict=True)
        counts = (3, 15, 15)
        # Upstream runs empty separately and registers 47 other inputs.
        # Check issue135 and the two largest water inputs individually.
        # The other 44 use the strict driver's completed prefixes.
        fixtures = registered_cases(include)
        if fixtures:
            if fixtures.pop("issue135") != (stalled_rows[0], 1):
                raise ValueError("Expected the original issue135 input")
            for name, count in (("water_huge", 5177), ("water_huge2", 4462)):
                polygon, triangles = fixtures.pop(name)
                if triangles != count:
                    raise ValueError(f"Wrong triangle count for {name}")
                stalled_names += (name,)
                stalled_rows += (polygon,)
                counts += (3 * triangles,)
                print(f"Checking all {triangles} triangles from {name}")

        # One reference invocation for the incomplete checks and the
        # additional registered polygons. Validate every published count.
        stalled_data = b"\n".join(stalled_rows) + b"\n"
        extra = b"".join(row + b"\n" for row, _ in fixtures.values())
        counts += tuple(3 * n for _, n in fixtures.values())
        results = run([*prefix, cpp], stalled_data + extra).splitlines()
        for name, row, count in zip(
            (*stalled_names, *fixtures), results, counts, strict=True
        ):
            fields = row.split()
            if len(fields) != count + 1 or int(fields[0]) != count:
                raise ValueError(f"Unexpected reference indices on {name}")
        partial = results[: len(stalled_names)]
        original = results[len(stalled_names) :]

        input_rows = input_reference(carbon, build, prefix)
        writers = [cpp]
        for mode in ("default", "none", "speed"):
            binary = build / mode
            writers.append(binary)
            flags = [] if mode == "default" else [f"--optimize={mode}"]
            objects = []
            for other, unit in (
                ("main.carbon", "earcut.carbon"),
                ("earcut.carbon", "main.carbon"),
                ("earcut.carbon", "stalled_test.carbon"),
                ("earcut.carbon", "input_test.carbon"),
            ):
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
                        other,
                        unit,
                    ]
                )
                objects.append(obj)
            library, driver_main, stalled_main, input_main = objects
            run([carbon, "link", f"--output={binary}", library, driver_main])
            result = run([*prefix, binary], data)
            compare(mode, names, expected, result)
            check_geometry(shapes, result.splitlines()[-len(shapes) :])

            caller = build / f"{mode}_stalled"
            run([carbon, "link", f"--output={caller}", library, stalled_main])
            compare(
                f"{mode} on incomplete rings",
                stalled_names,
                partial,
                run([*prefix, caller], stalled_data),
            )

            if fixtures:
                compare_registered(
                    mode, binary, caller, prefix, fixtures, original
                )
                print(f"{mode} matched all 47 Mapbox fixtures and empty")

            reader = build / f"{mode}_input"
            run([carbon, "link", f"--output={reader}", library, input_main])
            observed = run([*prefix, reader], INPUT_CASES)
            if observed != input_rows:
                raise ValueError(
                    f"{mode} read a different mesh\n"
                    f"expected {input_rows!r}\nreceived {observed!r}"
                )
            print(f"{mode} matched input status, offsets and coordinates")

            # The driver must reject each incomplete or malformed polygon.
            for name, row in (
                *zip(stalled_names, stalled_rows, strict=True),
                ("short pair", b"1 3 1 2 0 0 3"),
                ("index overflow", b"2 1 -3 5 2147483647"),
                ("NaN", b"1 1 nan 0"),
                ("infinity", b"1 1 0 inf"),
            ):
                rejected = subprocess.run(
                    [*prefix, binary],
                    input=row,
                    stdout=subprocess.PIPE,
                    timeout=60,
                )
                if rejected.returncode != 2 or rejected.stdout:
                    raise ValueError(
                        f"{mode} on {name} expected exit 2 and no output, "
                        f"got exit {rejected.returncode} and "
                        f"{len(rejected.stdout)} bytes"
                    )

        # End the input at the last coordinate. Check the normal row first,
        # then give stdout a read-only descriptor so the write fails even
        # if the program buffers the entire row until its final flush.
        index = names.index("square")
        square = lines[index].encode("ascii")
        for binary in writers:
            if run([*prefix, binary], square) != expected[index] + b"\n":
                raise ValueError(f"{binary.name} failed on square without LF")
            with Path(os.devnull).open("rb") as read_only:
                failed = subprocess.run(
                    [*prefix, binary],
                    input=square,
                    stdout=read_only,
                    timeout=60,
                )
            if failed.returncode != 2:
                raise ValueError(
                    f"{binary.name} on output failure expected exit 2, "
                    f"got {failed.returncode}"
                )
        print("C++ and all three Carbon drivers reported the output failure")


if __name__ == "__main__":
    main()
