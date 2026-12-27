// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//   12
//
// Both Slot and Digit adapt MaybeUnformed(i32). Viewing a live Slot as
// Digit keeps that qualifier and must use Digit's assignment operator.

import Core library "io";
class Slot {
  adapt Core.MaybeUnformed(i32);
  impl as Core.UnformedInit {}
}
class Digit {
  adapt Slot;
  impl as Core.UnformedInit {}
  impl as Core.Copy {
    fn Op(self) -> Self {
      returned var r: Self;
      r unsafe as i32 = self unsafe as i32;
      return var;
    }
  }
  impl as Core.AssignWith(Self) {
    fn Op(ref self, d: Self) {
      self unsafe as i32 = (self unsafe as i32) * 10 + (d unsafe as i32);
    }
  }
}
fn Set[template S: type](ref dst: S, d: Digit) { dst as Digit = d; }

fn Run() -> i32 {
  var a: Slot;
  a unsafe as i32 = 1;
  var d: Digit;
  d unsafe as i32 = 2;
  a as Digit = d;
  Core.Print(a unsafe as i32);
  var e: Digit;
  e unsafe as i32 = 1;
  e = d;
  Core.Print(e unsafe as i32);
  a unsafe as i32 = 1;
  Set(ref a, d);
  Core.Print(a unsafe as i32);
  return 0;
}
