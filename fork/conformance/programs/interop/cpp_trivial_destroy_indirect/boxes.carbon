// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "boxes";

import Cpp inline '''c++
#ifndef CARBON_TEST_POINT_DEFINED
#define CARBON_TEST_POINT_DEFINED
struct Point { int n; ~Point() = default; };
#endif
''';
import library "points";

alias Item = PointType;
class Holder { var p: PointType; }

fn Get() -> Item { return Make(); }
