// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   -4
//   3
//   -3
//   6
//   -6
//   5
//   -5
//   7
//   -7
//   8
//   -8
//   9
//   10
//   -10
//   12
//   -12
//
// The object that `as` makes from a literal is a temporary (docs/design/
// values.md, "Temporary materialization" and "Ephemeral reference
// expressions"), which a `ref self` method and the destructor can write to,
// also if all its fields are constant. The same in a template and with the
// types written in, for a field and the base class part of the object, for an
// object that an `eval` function returns, and through a pointer to the object.

import Core library "io";

class Counter {
  var n: i32;
  fn Increment(ref self) -> i32 {
    self.n += 1;
    return self.n;
  }
  eval fn Address(ref self) -> Counter* { return &self; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      self.n = -self.n;
      Core.Print(self.n);
    }
  }
}

class Holder {
  var counter: Counter;
}

base class Base {
  var n: i32;
  fn Increment(ref self) -> i32 {
    self.n += 1;
    return self.n;
  }
}

class Derived {
  extend base: Base;
  var m: i32;
}

interface Bump {
  fn Op(ref self) -> i32;
}

impl i32 as Bump {
  fn Op(ref self) -> i32 {
    self += 1;
    return self;
  }
}

fn Get(counter: Counter) -> i32 { return counter.n; }

eval fn Make(n: i32) -> Counter { return {.n = n}; }

fn InTemplate(template N: i32) {
  Core.Print(({.n = N} as Counter).Increment());
  Core.Print(Get({.n = N} as Counter));
}

fn Run() -> i32 {
  InTemplate(3);
  Core.Print(({.n = 5} as Counter).Increment());
  Core.Print(Get({.n = 5} as Counter));
  Core.Print(({.counter = {.n = 6}} as Holder).counter.Increment());
  Core.Print(Make(7).Increment());
  Core.Print(({.base = {.n = 8}, .m = 1} as Derived).Increment());
  Core.Print(({.n = 9} as Counter).Address()->Increment());
  Core.Print(({.n = 11} as Counter).n.(Bump.Op)());
  return 0;
}
