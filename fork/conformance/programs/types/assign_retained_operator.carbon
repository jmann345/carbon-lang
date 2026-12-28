// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   123
//
// Only AssignWith(i32) accepts the right operand. Initializing Digit
// from an i32 would be ill-formed.

import Core library "io";
class Slot {
  adapt Core.MaybeUnformed(i32);
  impl as Core.UnformedInit {}
}
class Digit {
  adapt Slot;
  impl as Core.UnformedInit {}
  impl as Core.AssignWith(i32) {
    fn Op(ref self, n: i32) {
      self unsafe as i32 = (self unsafe as i32) * 10 + n;
    }
  }
}

fn Set[template S: type](ref dst: S, n: i32) { dst as Digit = n; }

fn Run() -> i32 {
  var a: Slot;
  a unsafe as i32 = 1;
  a as Digit = 2 as i32;
  Core.Print(a unsafe as i32);
  Set(ref a, 3);
  Core.Print(a unsafe as i32);
  return 0;
}
