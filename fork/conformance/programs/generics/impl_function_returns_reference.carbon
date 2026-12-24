// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   107
//   8
//   8
//   9
//   9
//   7
//
// The function of an impl can return a reference where the interface declares a new
// object or a value. The categories differ, so a thunk converts the result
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
interface GetInt { fn GetInt(ref self) -> i32; }
interface GetValue { fn GetValue(ref self) -> val i32; }

class Holder {
  var number: Number;
  var int: i32;
}
impl Holder as Get {
  fn GetNumber(ref self) -> ref Number { return self.number; }
}
impl Holder as GetInt {
  fn GetInt(ref self) -> ref i32 { return self.int; }
}
impl Holder as GetValue {
  fn GetValue(ref self) -> ref i32 { return self.int; }
}

fn Generic[T: Get & GetInt & GetValue](ref holder: T) {
  let number: Number = holder.(Get.GetNumber)();
  Core.Print(number.n);
  Core.Print(holder.(GetInt.GetInt)());
}
fn GenericValue[T: GetValue](ref holder: T) {
  Core.Print(holder.(GetValue.GetValue)());
}

fn Run() -> i32 {
  var holder: Holder = {.number = {.n = 7}, .int = 8};
  var number: Number = holder.(Get.GetNumber)();
  Core.Print(number.n);
  Generic(ref holder);
  Core.Print(holder.(GetInt.GetInt)());
  holder.int = 9;
  Core.Print(holder.(GetValue.GetValue)());
  GenericValue(ref holder);
  Core.Print(holder.number.n);
  return 0;
}
