// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   5
//   999
//   105
//   105
//
// The view through raw storage has the type of a checked parameter, and the
// object that of a template parameter. The object is live at both ends, so its
// old value 2 is destroyed.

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

fn ViaRaw[U: Core.Copy & Core.Destroy, template S: type, template R: type](
    ref live: S, unused tag: U, src: R) {
  (live unsafe as Core.MaybeUnformed(U)) unsafe as U = src;
}

fn Run() -> i32 {
  var d: Owner;
  d unsafe as i32 = 5;
  var b: Owner;
  b unsafe as i32 = 2;
  ViaRaw(ref b, d, d);
  Core.Print(b unsafe as i32);
  Core.Print(999);
  return 0;
}
