// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "box";

import Cpp inline '''c++
struct Point { int n; };
inline Point MakePoint(int n) { return {n}; }
''';

class Box(T: Core.Destroy) { var item: T; }

fn Wrap(n: i32) -> Box(Cpp.Point) { return {.item = Cpp.MakePoint(n)}; }
fn ReadBox(b: Box(Cpp.Point)) -> i32 { return b.item.n; }
