// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   13
//   -13
//   3
//   -3
//
// An override with the same signature except for the type of `self` can be
// used directly (docs/design/classes.md, "Signature differences in
// overrides"). A thunk that adjusts `self` must pass the copy the caller
// made for `arg`. The original and the modified copy each die once.

import Core library "io";

class Argument {
  var x: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100);
      return {.x = self.x};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.x); }
  }
}

base class Base {
  virtual fn Add(unused ref self, var arg: Argument) -> i32 { return arg.x; }
}

class Derived {
  extend base: Base;
  var delta: i32;
  override fn Add(ref self, var arg: Argument) -> i32 {
    arg.x += self.delta;
    return arg.x;
  }
}

fn Run() {
  var d: Derived = {.base = {}, .delta = 10};
  var arg: Argument = {.x = 3};
  Core.Print(Base.Add(ref d, arg));
  Core.Print(arg.x);
}
