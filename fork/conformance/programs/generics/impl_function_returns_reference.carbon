// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH a checked generic reads a pointer as an object if the function of an impl returns `ref` and the interface declares a new object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   107
//   7
//
// The function of an impl can return a reference where the interface declares a new
// object. The categories differ, so a thunk converts the result
// (docs/design/generics/details.md, "`impl` members vs `interface` members"): the
// caller gets a copy, also in a checked generic, which knows only the interface.

import Core library "io";

class Number {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 100}; }
  }
}

interface Get { fn GetNumber(ref self) -> Number; }

class Holder { var number: Number; }
impl Holder as Get {
  fn GetNumber(ref self) -> ref Number { return self.number; }
}

fn Print[T: Get](ref holder: T) {
  var number: Number = holder.(Get.GetNumber)();
  Core.Print(number.n);
}

fn Run() -> i32 {
  var holder: Holder = {.number = {.n = 7}};
  var number: Number = holder.(Get.GetNumber)();
  Core.Print(number.n);
  Print(ref holder);
  Core.Print(holder.number.n);
  return 0;
}
