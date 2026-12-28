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
//
// Recorded with Mapbox Earcut v2.2.4. The sibling library points to the
// port itself. Keep the output for empty input, a point, a square, a concave
// ring with reversed winding, a closed ring, a line and repeated vertices.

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
