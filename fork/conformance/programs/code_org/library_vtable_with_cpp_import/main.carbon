// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   12
//
// The library "shapes" imports C++ and defines a class with a virtual method
// whose parameter type this file never completes. Making an object of that
// class lowers its vtable here, which must not lower the library's own
// declarations, the C++ ones among them.

library "main";

import Core library "io";
import library "shapes";

fn Run() -> i32 {
  var s: Shape = {.k = 3};
  Core.Print(Scale(s.k));
  Core.Print(AreaOf(&s, 4));
  return 0;
}
