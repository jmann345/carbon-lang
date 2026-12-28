// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   3
//   102
//   3
//   103
//
// A compatible view preserves the old object's lifetime. End it before
// storing the copy, both directly and when replaying a template.

import Core library "io";
class Slot {
  adapt Core.MaybeUnformed(i32);
  impl as Core.UnformedInit {}
}

class Owner {
  adapt Slot;
  impl as Core.UnformedInit {}
  impl as Core.Copy {
    fn Op(self) -> Self {
      returned var r: Self;
      r unsafe as i32 = self unsafe as i32;
      return var;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(100 + (self unsafe as i32)); }
  }
}

fn Set[template S: type](ref dst: S, d: Owner) { dst as Owner = d; }

fn Run() -> i32 {
  var a: Slot;
  a unsafe as i32 = 1;
  var b: Slot;
  b unsafe as i32 = 2;
  var d: Owner;
  d unsafe as i32 = 3;
  a as Owner = d;
  Core.Print(a unsafe as i32);
  Set(ref b, d);
  Core.Print(b unsafe as i32);
  return 0;
}
