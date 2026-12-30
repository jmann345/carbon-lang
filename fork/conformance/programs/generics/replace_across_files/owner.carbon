// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Core library "io";

class Owner {
  var n: i32;
  var m: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100, .m = self.m};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

class Box(T: Core.Copy & Core.Destroy) {
  var v: T;
}

fn Swap[T: Core.Copy & Core.Movable](a: T*, b: T*) {
  var t: T = *a;
  *a = *b;
  *b = t;
}

fn Put[T: Core.Copy & Core.Movable](ref b: Box(T), v: T) { b = {.v = v}; }
