// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A class of a library may give a field a default that is not a constant, such
// as a function call (docs/design/classes.md, "Defaults"). Another file can
// still use the class with a literal that names every field.

import Core library "io";
import library "defaults";

fn Run() -> i32 {
  var h: Holder = {.a = 2, .b = 3};
  Core.Print(h.a + h.b);
  return 0;
}
