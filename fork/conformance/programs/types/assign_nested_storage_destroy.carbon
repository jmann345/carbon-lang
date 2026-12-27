// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//   200
//   100

// The payload itself adapts MaybeUnformed. Casting its slot to the
// payload type removes exactly one layer, so this is initialization.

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
    fn Op(ref self) { Core.Print(100); }
  }
}

fn Template[template T: Core.Copy & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), src: T) {
  raw unsafe as T = src;
}

fn Run() -> i32 {
  var d: Owner;
  d unsafe as i32 = 5;
  var a: Core.MaybeUnformed(Owner);
  a unsafe as Owner = d;
  Core.Print((a unsafe as Owner) unsafe as i32);
  var c: Core.MaybeUnformed(Owner);
  Template(ref c, d);
  Core.Print((c unsafe as Owner) unsafe as i32);
  Core.Print(200);
  return 0;
}
