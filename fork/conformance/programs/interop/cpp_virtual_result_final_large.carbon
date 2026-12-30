// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//   7

import Core library "io";
import Cpp inline '''c++
struct Shape { virtual ~Shape() {} };
''';
class Result { var id: i32; var p: i64; var q: i64; }
base class Square {
  extend base: Cpp.Shape;
  virtual fn New(unused self, n: i32) -> Result { return {.id = n + 1, .p = 0, .q = 0}; }
}
class Derived {
  extend base: Square;
  override fn New(unused self, n: i32) -> Result { return {.id = n + 2, .p = 0, .q = 0}; }
}
fn CallNew(square: Square*) -> i32 { return square->New(5).id; }
fn Run() -> i32 {
  var square: Square = {.base = Cpp.Shape.Shape()};
  var derived: Derived = {.base = {.base = Cpp.Shape.Shape()}};
  Core.Print(CallNew(&square));
  Core.Print(CallNew(&derived));
  // Direct control: the static type is final here.
  Core.Print(derived.New(5).id);
  return 0;
}
