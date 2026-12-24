// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "numbers";

interface GetLong { fn Get(self) -> i64; }

class Number { var n: i32; }
impl Number as GetLong { fn Get(self) -> i32 { return self.n; } }
impl Number as Core.ImplicitAs(i64) {
  fn Convert(self) -> i32 { return self.n; }
}

class Outer {
  class Inner {
    var n: i32;
    impl as GetLong { fn Get(self) -> i32 { return self.n; } }
  }
}

class Wrapped(T: type) {
  var n: i32;
  impl as GetLong { fn Get(self) -> i32 { return self.n; } }
}

class Copied {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> {.n: i32} { return {.n = self.n + 1}; }
  }
}
