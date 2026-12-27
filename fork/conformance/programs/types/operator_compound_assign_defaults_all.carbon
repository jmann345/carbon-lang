// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// EXPECT-EXIT: 33
// EXPECT-STDOUT:
//   1
//   1
//   1
//   1
//   1
//   1
//   42
//
// `a $= b` means `a = a $ b` for each of `+`, `-`, `*`, `/` and `%` when a
// type has the operator and an assignment that takes its result, also in
// generic code; a type's own compound assignment takes precedence
// (docs/design/assignment.md, "Defaults").

import Core library "io";

class M {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  // Prints 1 for each assignment, so each compound assignment shows here.
  impl as Core.AssignWith(Self) {
    fn Op(ref self, m: Self) { Core.Print(1); self.n = m.n; }
  }
  impl as Core.AddWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n + k}; }
  }
  impl as Core.SubWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n - m.n}; }
  }
  impl as Core.MulWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n * m.n}; }
  }
  impl as Core.DivWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n / m.n}; }
  }
  impl as Core.ModWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n % m.n}; }
  }
}

class Own {
  var n: i32;
  impl as Core.AddWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n + m.n}; }
  }
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.AddAssignWith(Self) {
    fn Op(ref self, m: Self) { Core.Print(42); self.n = self.n + m.n * 10; }
  }
}

fn AddInGeneric[T: Core.AddAssignWith(i32)](ref a: T, k: i32) { a += k; }

fn Run() -> i32 {
  var a: M = {.n = 10};
  a += 5 as i32;          // 15
  a -= {.n = 3} as M;     // 12
  a *= {.n = 2} as M;     // 24
  a /= {.n = 5} as M;     // 4
  a %= {.n = 3} as M;     // 1
  AddInGeneric(ref a, 4); // 5
  var o: Own = {.n = 1};
  o += {.n = 2} as Own;   // 21, by Own's own impl
  var i: i32 = 3;
  i += 4;                 // 7
  return a.n + o.n + i;
}
