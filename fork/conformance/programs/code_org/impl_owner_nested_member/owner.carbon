// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

interface Op { default fn Get() {} }
class Token {}
impl Token as Op {}

interface Label(T: type) {
  fn Read(self) -> i32;
  fn Tag() -> i32;
}

class Outer {
  class Row {
    var n: i32;
    impl as Label(typeof(Token.(Op.Get))) {
      fn Read(self) -> i32 { return self.n + 10; }
      fn Tag() -> i32 { return 31; }
    }
    impl as Label(i32) {
      fn Read(self) -> i32 { return self.n + 20; }
      fn Tag() -> i32 { return 42; }
    }
  }
}
