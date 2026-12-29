// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//
// The field `base` of a struct is an object of its own, so it gets the vtable
// pointer of a class of another library.

import Core library "io";
import library "lib";

fn Run() {
  var parts: {.base: Shape, .k: i32} = {.base = Shape.Make(3), .k = 7};
  Core.Print(parts.base.Get() + parts.k);
}
