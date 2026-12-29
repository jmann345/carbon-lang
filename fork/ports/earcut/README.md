# Earcut in Carbon

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

[Mapbox Earcut v2.2.4](https://github.com/mapbox/earcut.hpp/tree/4811a2b69b91f6127a75e780de6e2113609ddabb)
turns polygons into triangles. Carbon joins the holes to the outer ring, clips
ears and retries after filtering points, curing small intersections or splitting
the polygon. C++ provides text I/O and storage whose addresses stay fixed as new
vertices are added.

From this directory, use Python 3.10 or later, a complete Carbon toolchain
and the original Mapbox checkout. The script checks the header version,
builds both programs with the same toolchain in a temporary directory and
compares every index in order at the default optimization level and with
`--optimize=none` and `--optimize=speed`. It needs no network access.

```sh
python3 -B earcut_test.py --carbon /path/to/carbon \
  --include /path/to/earcut.hpp/include
```

The `Fork ports` workflow runs this comparison for each pull request that
changes `fork/ports`. It is not part of the merge gate, so a reviewer of a
port has to look at its result.

The input `1 4 0 0 1 0 1 1 0 1` describes one ring, four vertices and four
coordinate pairs. A row of output starts with the index count. For this
square the programs print `6 2 3 0 0 1 2`, the triangles (2, 3, 0) and
(0, 1, 2). Each new polygon starts with an empty arena.

If a ring still stalls after splitting, the port exits with status 2 and
prints no row for that polygon. Mapbox can return a partial list of indices
in this case. The comparison checks that the port rejects such a ring.

Use `--memcheck` with Valgrind on PATH to run the original and each
Carbon executable under Memcheck. The comparison fails on a memory error
or a definite, indirect or possible leak.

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
