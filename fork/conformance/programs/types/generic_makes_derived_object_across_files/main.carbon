// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   307
//   309
//
// A generic function of a library makes an object of a class that inherits its
// vtable pointer from its generic parameter. The file that calls it gets the
// vtable of that class.

import Core library "io";
import library "shapes";

fn Run() -> i32 {
  Core.Print(MakeAndGet(7));
  Core.Print(MakeAndGet(9));
  return 0;
}
