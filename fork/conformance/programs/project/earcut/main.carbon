// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-Ifork/ports/earcut
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   6 2 3 0 0 1 2
//   9 4 3 2 2 1 0 0 4 2
//   6 3 0 1 1 2 3
//   0
//   6 4 0 2 2 3 4
//   3 4 0 1
//   36 8 4 5 9 7 0 3 0 7 9 0 1 3 7 8 6 4 8 8 9 1 2 3 8 6 8 1 2 8 5 5 6 1 1 2 5
//   9 4 2 0 4 0 1 1 2 4
//   6 0 5 1 3 2 4
//   3 1 0 2
//   9 5 3 4 0 3 5 5 4 0
//   3 2 4 0
//
// Recorded with Mapbox Earcut v2.2.4. The sibling library points to the
// port itself. Keep the output for empty input, a point, a square, a concave
// ring with reversed winding, a closed ring, a line, repeated vertices
// and a rectangle with two holes in reverse x order. The five-point ring
// with a repeated (2, 4) checks the turn of a point inside an ear.
// The last five polygons exercise local repair, splitting, filtering a
// reverse cut, choosing between sectors and a hole touching the edge.
// Run from the repository root so the -I flag can find bridge.h.

import library "earcut";
import Cpp inline '''c++
#include <iostream>
#include <sstream>

std::istringstream polygons(R"(
0
1 1 3 5
1 4 0 0 1 0 1 1 0 1
1 5 0 0 0 4 2 2 4 4 4 0
1 5 0 0 1 0 1 1 0 1 0 0
1 5 0 0 1 0 2 0 3 0 4 0
1 6 0 0 4 0 4 0 4 4 0 4 0 4
1 5 1 0 2 4 2 1 2 4 1 1
3 4 0 0 14 0 14 10 0 10 3 7 6 10 8 10 4 3 2 2 3 5 5 3
2 4 4 1 2 2 2 0 2 1 1 3 1
1 6 4 4 1 3 4 3 0 0 1 3 0 4
2 3 0 3 3 0 1 0 1 4 0
2 5 4 5 0 4 0 1 0 4 3 2 1 3 4
2 4 4 3 0 1 0 1 4 0 1 4 0
)");

std::streambuf* saved;
void SetInput() { saved = std::cin.rdbuf(polygons.rdbuf()); }
void RestoreInput() { std::cin.rdbuf(saved); }
''';

fn Run() -> i32 {
  Cpp.SetInput();
  let status: i32 = Earcut();
  Cpp.RestoreInput();
  return status;
}
