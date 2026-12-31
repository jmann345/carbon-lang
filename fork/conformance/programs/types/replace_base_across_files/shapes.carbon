// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

base class Shape {
  var n: i32;
  var k: i8;
  virtual fn Id(unused self) -> i32 { return 1; }
}
base class Box(T: type) {
  var n: i32;
  var p: T*;
  virtual fn Id(unused self) -> i32 { return 1; }
}
fn CallId(p: Shape*) -> i32 { return p->Id(); }
