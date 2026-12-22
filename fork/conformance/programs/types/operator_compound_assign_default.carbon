// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// KNOWN-FAIL: COMPILE-FAIL `a += b` is rejected for a type that implements `Core.AddWith` and `Core.AssignWith`
// EXPECT-EXIT: 42
//
// `a += b` means `a = a + b` for a class that has only `+` and assignment:
// Carbon provides a default (docs/design/assignment.md, "Defaults").

class Meters {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.AssignWith(Self) { fn Op(ref self, m: Self) { self.n = m.n; } }
  impl as Core.AddWith(Self) where .Result = Self {
    fn Op(self, m: Self) -> Self { return {.n = self.n + m.n}; }
  }
}

fn Run() -> i32 {
  var total: Meters = {.n = 30};
  let step: Meters = {.n = 12};
  total += step;
  return total.n;
}
