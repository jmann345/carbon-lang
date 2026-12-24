// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// KNOWN-FAIL: COMPILE-FAIL an `impl` of `Core.Copy` for one specific of a generic class keeps the others out of a `union`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A field of a `union` must be trivially copyable. A `Box(i32)` is, because the
// `impl` is for `Box(File)` (docs/design/unions.md, "Trivially destructible and
// trivially copyable types").

import Core library "io";
import library "box";

class File { var descriptor: i32; }
impl Box(File) as Core.Copy {
  fn Op(self) -> Self {
    return {.value = {.descriptor = self.value.descriptor}};
  }
}

union Number {
  var box: Box(i32);
  var word: i32;
}

fn Run() {
  var number: Number = {.word = 5};
  Core.Print(number.word);
}
