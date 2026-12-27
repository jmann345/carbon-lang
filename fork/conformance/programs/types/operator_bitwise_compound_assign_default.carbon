// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// KNOWN-FAIL: COMPILE-FAIL `a &= b` is rejected for a type that implements `Core.BitAndWith` and `Core.AssignWith`; the defaults cover only `+`, `-`, `*`, `/` and `%`
// EXPECT-EXIT: 12
//
// `a &= b` means `a = a & b` for a class that has only `&` and assignment:
// Carbon provides a default (docs/design/assignment.md, "Defaults").

class Mask {
  var n: i32;
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.BitAndWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n & m.n}; }
  }
}

fn Run() -> i32 {
  var m: Mask = {.n = 14};
  let k: Mask = {.n = 13};
  m &= k;
  return m.n;
}
