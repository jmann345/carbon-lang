// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   -1
//   50
//   102
//   -102
//   60
//   -102
//   -2
//   104
//   -3
//   50
//   104
//   -104
//   60
//   -104
//   -4
//   106
//   -5
//   50
//   106
//   -106
//   60
//   -106
//   -6
//
// A right operand that leaves the function by `?` destroys the part that it has
// made, and the old value stays alive. An object prints minus its number when it
// is destroyed, and a copy prints its own number, which is 100 more.

import Core library "io";

class Small {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
class Large {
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

fn Find(found: bool) -> Core.Optional(i32) {
  if (found) {
    return Core.Optional(i32).Some(8);
  }
  return Core.Optional(i32).None();
}

fn Copy[T: Core.Copy](v: T) -> T { return v; }

fn Set[T: Core.Copy & Core.Movable](ref t: (T, i32), v: T, found: bool)
    -> Core.Optional(i32) {
  t = (Copy(v), Find(found)?);
  return Core.Optional(i32).Some(t.1);
}

fn SetTwice[T: Core.Copy & Core.Movable](ref t: (T, i32), v: T) {
  Set(ref t, v, true);
  Core.Print(50);
  Set(ref t, v, false);
  Core.Print(60);
}

fn SmallCase() {
  var v: Small = {.n = 2};
  var t: (Small, i32) = ({.n = 1}, 0);
  SetTwice(ref t, v);
}

fn LargeCase() {
  var v: Large = {.n = 4, .m = 0};
  var t: (Large, i32) = ({.n = 3, .m = 0}, 0);
  SetTwice(ref t, v);
}

fn TupleCase() {
  var v: (Small,) = ({.n = 6},);
  var t: ((Small,), i32) = (({.n = 5},), 0);
  SetTwice(ref t, v);
}

fn Run() {
  SmallCase();
  LargeCase();
  TupleCase();
}
