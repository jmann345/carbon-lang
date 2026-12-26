// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//
// An arm of an `if` expression in a checked generic can make an object of a
// class that adapts a `T*`. The value of the arm, a `T`, does not refer to that
// object.

import Core library "io";

class Ref(T: type) {
  adapt T*;
  fn Get(self) -> val T { return *(self as T*); }
}
fn Same[T: type](p: T*) -> T* { return p; }
fn MakeRef[T: type](p: T*) -> Ref(T) { return Same(p) as Ref(T); }

fn Pick[T: Core.Copy & Core.Destroy](p: T*, c: bool, b: T) -> T {
  let r: T = if c then MakeRef(p).Get() else b;
  return r;
}

fn Run() -> i32 {
  var x: i32 = 5;
  Core.Print(Pick(&x, true, 6 as i32));
  Core.Print(Pick(&x, false, 6 as i32));
  return 0;
}
