// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//   8
//   6
//   7
//
// In a checked generic, nothing says that `Ref(T)` has no destructor. An expanded
// statement can use such an object all the same, and an element of a pack can be
// converted to one, also as a part of a tuple.

import Core library "io";

class Ref(T: type) {
  adapt T*;
  fn Get(self) -> val T { return *(self as T*); }
}
fn Same[T: type](p: T*) -> T* { return p; }
fn MakeRef[T: type](p: T*) -> Ref(T) { return Same(p) as Ref(T); }
impl forall [T: type] T* as Core.ImplicitAs(Ref(T)) {
  fn Convert(self) -> Ref(T) { return MakeRef(self); }
}

fn PrintSums[T: Core.Destroy & Core.ImplicitAs(i32)](p: T*, ... each n: i32) {
  ... Core.Print(each n + (MakeRef(p).Get() as i32));
}

class Printer(T: Core.ImplicitAs(i32)) {
  fn PrintAll(... each r: (Ref(T), i32)) {
    ... Core.Print((each r).1 + ((each r).0.Get() as i32));
  }
}
fn Forward[T: Core.ImplicitAs(i32)](... each p: (T*, i32)) {
  Printer(T).PrintAll(... each p);
}

fn Run() {
  var x: i32 = 5;
  PrintSums(&x, 1, 2, 3);
  Forward((&x, 1), (&x, 2));
}
