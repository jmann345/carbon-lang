// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes after it rejects a template action on a pack of different types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   5
//   105
//   105
//
// The form of assign_mixed_view_live for each element of a pack. The object is
// live, so its old value 2 is destroyed.

import Core library "io";

class Owner {
  adapt Core.MaybeUnformed(i32);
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

fn ViaRaw[template S: type, ... each U: Core.Copy & Core.Destroy](
    ref live: S, ... each src: each U) {
  ... (live unsafe as Core.MaybeUnformed(each U)) unsafe as each U = each src;
}

fn Run() -> i32 {
  var d: Owner;
  d unsafe as i32 = 5;
  var b: Owner;
  b unsafe as i32 = 2;
  ViaRaw(ref b, d);
  Core.Print(b unsafe as i32);
  return 0;
}
