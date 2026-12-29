// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL lowering aborts when an `eval` implementation that returns a reference is called through a generic and the interface's `eval` function declares a value result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   4
//
// As in impl_ref_to_val, but both functions can run during compilation. The
// call here runs when the program runs.

import Core library "io";

interface Get { eval fn Read(ref self) -> val i32; }

class Box { var n: i32; }

impl Box as Get {
  eval fn Read(ref self) -> ref i32 { return self.n; }
}

fn Read[T: Get](ref x: T) -> i32 { return x.(Get.Read)() + 1; }

fn Run() {
  var box: Box = {.n = 4};
  Core.Print(Read(ref box));
  Core.Print(box.(Get.Read)());
}
