// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH raw storage still uses AssignWith
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//   5

// The payload itself adapts MaybeUnformed. Casting its slot to the
// payload type removes exactly one layer, so this is initialization.

import Core library "io";

class Slot {
  adapt Core.MaybeUnformed(i32);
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
      self unsafe as i32 = 100 + (d unsafe as i32);
    }
  }
}

fn Checked[T: Core.Copy & Core.Assign & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Template[template T: Core.Copy & Core.Assign & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Run() -> i32 {
  var d: Slot;
  d unsafe as i32 = 5;
  var a: Core.MaybeUnformed(Slot);
  a unsafe as Slot = d;
  Core.Print((a unsafe as Slot) unsafe as i32);
  var b: Core.MaybeUnformed(Slot);
  Checked(ref b, d);
  Core.Print((b unsafe as Slot) unsafe as i32);
  var c: Core.MaybeUnformed(Slot);
  Template(ref c, d);
  Core.Print((c unsafe as Slot) unsafe as i32);
  return 0;
}
