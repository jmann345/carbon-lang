# Earcut in Carbon

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

[Mapbox Earcut v2.2.4](https://github.com/mapbox/earcut.hpp/tree/4811a2b69b91f6127a75e780de6e2113609ddabb)
turns polygons into triangles. Carbon reads each polygon, creates the nodes,
joins the holes to the outer ring and clips ears. It retries after filtering
points, curing small intersections or splitting the polygon. C++ provides
stream I/O, the mesh layout and the standard containers.

From this directory, use Python 3.10 or later, a complete Carbon toolchain
and the original Mapbox header. The script checks the header version,
builds both programs with the same toolchain in a temporary directory and
compares every index in order at the default optimization level and with
`--optimize=none` and `--optimize=speed`. It needs no network access.

```sh
python3 -B earcut_test.py --carbon /path/to/carbon \
  --include /path/to/earcut.hpp/include
```

The advisory `Fork ports` workflow uses a full Mapbox checkout. It runs on
non-draft pull requests to trunk that change `fork/ports` or the workflow.
Check the `Compare Earcut` step separately from the merge gate.

The input `1 4 0 0 1 0 1 1 0 1` describes one ring, four vertices and four
coordinate pairs. A row of output starts with the index count. For this
square the programs print `6 2 3 0 0 1 2`, the triangles (2, 3, 0) and
(0, 1, 2).

Each iteration of the Carbon driver constructs a fresh `Mesh` in place
because its sentinel points to itself. `NewNode` appends a copy of the
sentinel to the mesh's `std::deque` and sets the index and coordinates.
Appending preserves the addresses of earlier nodes. The mesh goes out of
scope after each polygon and on early returns.

`ReadPolygon` fills a fresh mesh and returns 1 on success, 0 at end of input
and -1 on a malformed polygon. The driver discards partial input and exits
with status 2. A [test caller](input_test.carbon) compares the status,
ring offsets and coordinates with the [previous reader](input_test.cpp).
It checks empty rings, negative counts, overflow of the cumulative vertex
count, a subsequent valid polygon and a short coordinate pair.

If a ring still stalls after splitting, `Triangulate` returns `false` and
keeps the triangles from both halves of each split. The driver exits with
status 2 and prints no row for that polygon. The
[stalled ring test](stalled_test.carbon) checks the incomplete status and
prints the indices for comparison with Mapbox. The script exercises both
paths on `issue135` and two starting points of a ring reduced from
`water_huge2`.

With a full Mapbox checkout, the script reads all 47 registered fixtures
from `test/fixtures` beside `include`. It verifies the Git tree ID of the
fixture sources and `geometries.hpp`, the total ring and vertex counts
and each published triangle count. It compares every index in order with
the original library. The ordinary cases include the empty polygon.
A header-only installation skips the fixture directory. If present, the
directory must contain the complete v2.2.4 fixture set.

The full checkout adds `water_huge` and `water_huge2` to the incomplete
cases. For the 44 fixtures beyond those two and `issue135`, the script
records which polygons the driver rejects and checks their indices with
the test caller. Mapbox supplies no completion flag. The rejection list
must agree across all three optimization modes. It currently contains
`issue142` and `water`.

Use `--memcheck` with Valgrind on PATH, or select `memcheck` in a manual
workflow run, to check the original and each Carbon executable. The comparison
fails on a memory error or a definite, indirect or possible leak.

The [conformance program](../../conformance/programs/project/earcut/main.carbon)
feeds fourteen rows to the same library through a relative symlink. Two
of them require local repair and a split, respectively. Its expected output
comes from Mapbox v2.2.4.
Run conformance from the repository root so the include path resolves.
Fork CI needs neither the Mapbox header nor network access for this test.

This version uses double coordinates and signed 32-bit indices. The comparison
includes generated shapes with reversed winding, repeated vertices and holes.
For 21 integer cases it also checks triangle winding, area and every boundary
edge independently of C++. Inputs are trusted.

The [ISC license](LICENSE.md) covers Mapbox's algorithm and fixtures.
