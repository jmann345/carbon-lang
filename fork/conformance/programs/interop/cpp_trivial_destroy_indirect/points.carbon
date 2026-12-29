// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "points";

import Cpp inline '''c++
#ifndef CARBON_TEST_POINT_DEFINED
#define CARBON_TEST_POINT_DEFINED
struct Point { int n; ~Point() = default; };
#endif
''';

alias PointType = Cpp.Point;

inline Cpp '''c++
inline Point MakePoint() { return {7}; }
''';

fn Make() -> PointType { return Cpp.MakePoint(); }
