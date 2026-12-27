// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//   5
//   205
//   105
//
// A chain of two casts, of which the first removes the layer of the slot. Its
// type is concrete, that of a checked parameter, or that of a template
// parameter. No object is there yet, so nothing is destroyed before each 5. The
// slots are filled through an `i32` view, so that a wrong destructor prints a
// defined number.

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

class Alias {
  adapt Owner;
  impl as Core.UnformedInit {}
  impl as Core.Copy {
    fn Op(self) -> Self {
      returned var r: Self;
      r unsafe as i32 = self unsafe as i32;
      return var;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(200 + (self unsafe as i32)); }
  }
}

fn Direct(ref raw: Core.MaybeUnformed(Owner), src: Alias) {
  (raw unsafe as Owner) as Alias = src;
}

fn Mixed[U: Core.Destroy, template S: Core.Copy & Core.Destroy](
    ref raw: Core.MaybeUnformed(U), src: S) {
  (raw unsafe as U) as S = src;
}

fn AllTemplate[template U: Core.Destroy,
               template S: Core.Copy & Core.Destroy](
    ref raw: Core.MaybeUnformed(U), src: S) {
  (raw unsafe as U) as S = src;
}

fn Run() -> i32 {
  var d: Alias;
  d unsafe as i32 = 5;
  var a: Core.MaybeUnformed(Owner);
  (a unsafe as Owner) unsafe as i32 = 1;
  Direct(ref a, d);
  Core.Print((a unsafe as Owner) unsafe as i32);
  var b: Core.MaybeUnformed(Owner);
  (b unsafe as Owner) unsafe as i32 = 2;
  Mixed(ref b, d);
  Core.Print((b unsafe as Owner) unsafe as i32);
  var c: Core.MaybeUnformed(Owner);
  (c unsafe as Owner) unsafe as i32 = 3;
  AllTemplate(ref c, d);
  Core.Print((c unsafe as Owner) unsafe as i32);
  return 0;
}
