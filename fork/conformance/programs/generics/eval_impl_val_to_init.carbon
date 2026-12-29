// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH a generic call to an `eval` implementation that returns a value, where the interface's `eval` function declares a new object, reads a result that nothing wrote
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   5
//
// As in impl_val_to_init, but both functions can run during compilation. The
// call through the generic runs when the program runs.

import Core library "io";

interface Make { eval fn Get(self) -> {.a: i32, .b: i32}; }

impl {.a: i32, .b: i32} as Make {
  eval fn Get(self) -> val {.a: i32, .b: i32} { return self; }
}

fn ReadB[T: Make](x: T) -> i32 { return x.(Make.Get)().b; }

fn Run() {
  let p: {.a: i32, .b: i32} = {.a = 5, .b = 6};
  Core.Print(ReadB(p));
  Core.Print(p.(Make.Get)().a);
}
