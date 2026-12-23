// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 4
//
// The library "shapes" defines a class with a virtual function and a generic
// function. This file instantiates the generic one, so its code is compiled
// here. The class still has one vtable.

import library "shapes";

fn Run() -> i32 {
  var shape: Shape = MakeShape(4);
  return CountSides(1 as i32, &shape);
}
