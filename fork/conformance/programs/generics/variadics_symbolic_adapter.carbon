// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//   8
//
// In a checked generic, nothing says that `Ref(T)` has no destructor. An expanded
// statement can use such an object all the same.

import Core library "io";

class Ref(T: type) {
  adapt T*;
  fn Get(self) -> val T { return *(self as T*); }
}
fn Same[T: type](p: T*) -> T* { return p; }
fn MakeRef[T: type](p: T*) -> Ref(T) { return Same(p) as Ref(T); }

fn PrintSums[T: Core.Destroy & Core.ImplicitAs(i32)](p: T*, ... each n: i32) {
  ... Core.Print(each n + (MakeRef(p).Get() as i32));
}

fn Run() {
  var x: i32 = 5;
  PrintSums(&x, 1, 2, 3);
}
