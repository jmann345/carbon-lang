// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "pixel";

import Cpp inline '''c++
#ifndef POINT_H_
#define POINT_H_
struct Point { int x; int y; };
inline Point MakePoint(int x, int y) { return {x, y}; }
#endif
''';

class Pixel { adapt Cpp.Point; }

fn MakePixel(x: i32, y: i32) -> Pixel { return Cpp.MakePoint(x, y) as Pixel; }

fn Row(p: Pixel) -> i32 { return (p as Cpp.Point).y; }
