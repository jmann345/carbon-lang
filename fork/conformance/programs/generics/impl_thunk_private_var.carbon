// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   1013
//   -13
//   100
//   1017
//   -17
//
// The override receives the caller's private Token and lends it to Apply.
// Apply's thunk converts the result exactly once. Both result types have
// a value field, so reading it directly exposes a skipped conversion.

import Core library "io";

class Token {
  var value: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.value); }
  }
}

fn Make(value: i32) -> Token { return {.value = value}; }

class Adjusted { var value: i32; }
class Raw {
  var value: i32;
  impl as Core.ImplicitAs(Adjusted) {
    fn Convert(self) -> Adjusted {
      Core.Print(100);
      return {.value = 1000 + self.value};
    }
  }
}

interface Adjust {
  fn Apply(self, ref arg: Token) -> Adjusted;
}

class Worker { var delta: i32; }
impl Worker as Adjust {
  fn Apply(self, ref arg: Token) -> Raw {
    arg.value += self.delta;
    return {.value = arg.value};
  }
}

fn ApplyChecked[T: Adjust](worker: T, ref arg: Token) -> i32 {
  return worker.(Adjust.Apply)(ref arg).value;
}

base class Base {
  virtual fn Compute(unused self, var arg: Token, unused use_generic: bool)
      -> i32 {
    return arg.value;
  }
}

class Derived {
  extend base: Base;
  var worker: Worker;
  override fn Compute(self, var arg: Token, use_generic: bool) -> i32 {
    if (use_generic) {
      return ApplyChecked(self.worker, ref arg);
    }
    return self.worker.(Adjust.Apply)(ref arg).value;
  }
}

fn Run() {
  var d: Derived = {.base = {}, .worker = {.delta = 10}};
  let p: Base* = &d;
  Core.Print(p->Compute(Make(3), false));
  Core.Print(p->Compute(Make(7), true));
}
