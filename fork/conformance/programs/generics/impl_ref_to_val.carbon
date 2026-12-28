// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL lowering a reference as a val result uses its address as an integer
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   7
//
// A checked caller receives the integer through an interface declaring
// a value result. The implementation returns a reference to the field.

import Core library "io";

interface Get { fn Read(ref self) -> val i32; }

class Box { var n: i32; }

impl Box as Get {
  fn Read(ref self) -> ref i32 { return self.n; }
}

fn Read[T: Get](ref x: T) -> i32 { return x.(Get.Read)() + 1; }

fn Run() {
  var box: Box = {.n = 7};
  Core.Print(Read(ref box));
  Core.Print(box.n);
}
