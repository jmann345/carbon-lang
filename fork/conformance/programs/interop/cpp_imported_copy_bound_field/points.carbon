// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "points";

import Cpp inline '''c++
#ifndef CARBON_TEST_POINT_H_
#define CARBON_TEST_POINT_H_
struct Point { int n; };
inline Point MakePoint(int n) { return {n}; }
#endif
''';

// Request Point's copy before checking the type of Outer.item.
fn Warm(p: Cpp.Point) -> Cpp.Point { return p; }

class Box(T: Core.Copy) { var value: T; }
class Outer { var item: Box(Cpp.Point); }

fn Wrap(n: i32) -> Outer { return {.item = {.value = Cpp.MakePoint(n)}}; }
