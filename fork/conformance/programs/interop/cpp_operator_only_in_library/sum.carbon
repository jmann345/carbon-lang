// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "sum";

import Cpp inline '''c++
struct Meters {
  int value;
};
inline Meters operator+(Meters a, Meters b) { return {a.value + b.value}; }
''';

class Sum(T: Core.AddWith(Cpp.Meters)) {
  var count: i32;
}

fn MakeSum() -> Sum(Cpp.Meters) { return {.count = 3}; }
fn CountOf(sum: Sum(Cpp.Meters)) -> i32 { return sum.count; }
