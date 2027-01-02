// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   9
//   6
//   24
//   3
//
// Each bitwise `a $= b` means `a = a $ b` for a class that has only `$` and
// assignment (docs/design/assignment.md, "Defaults").

import Core library "io";

class M {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.BitAndWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n & m.n}; }
  }
  impl as Core.BitOrWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n | m.n}; }
  }
  impl as Core.BitXorWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n ^ m.n}; }
  }
  impl as Core.LeftShiftWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n << k}; }
  }
  impl as Core.RightShiftWith(i32) where .Result = Self {
    fn Op(self, k: i32) -> Self { return {.n = self.n >> k}; }
  }
}

fn Run() -> i32 {
  var m: M = {.n = 12};
  let a: M = {.n = 10};
  let b: M = {.n = 1};
  let c: M = {.n = 15};
  let two: i32 = 2;
  let three: i32 = 3;
  m &= a;
  Core.Print(m.n);
  m |= b;
  Core.Print(m.n);
  m ^= c;
  Core.Print(m.n);
  m <<= two;
  Core.Print(m.n);
  m >>= three;
  Core.Print(m.n);
  return 0;
}
