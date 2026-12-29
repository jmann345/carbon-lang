// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the vtable of a generic class is emitted in each file that uses it, which can't import a virtual function with a type that evaluates a call
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// As in code_org/object_of_library_class, this file makes an object of a class
// of another library and doesn't use the virtual function with such a type.

import Core library "io";
import library "shapes";

fn Run() -> i32 {
  var polygon: Polygon(i32) = {.base = {}, .sides = 3};
  let shape: Shape* = &polygon;
  Core.Print(shape->Sides());
  return 0;
}
