// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   42
//   7
//   11
//   42
//   9
//
// Defaults of associated constants (docs/design/generics/details.md,
// "Interface defaults"): a default that names another associated constant
// (`Element*`), a default that an impl overrides with `where`, a default that
// is an interface parameter, and `Self` as the default in a generic impl,
// read through a checked generic function.

import Core library "io";

interface Iter {
  let Element: type;
  default let Pointer: type = Element*;
  default let N: i32 = 42;
  fn Get(self) -> Element;
}

class A { var v: i32; }
impl A as Iter where .Element = i32 {
  fn Get(self) -> i32 { return self.v; }
}
class B { var v: i32; }
impl B as Iter where .Element = i32 and .N = 7 {
  fn Get(self) -> i32 { return self.v + 1; }
}

interface Add2(Right: type) {
  default let Result: type = Right;
  fn Op(self, r: Right) -> Result;
}
impl i32 as Add2(i64) {
  fn Op(self, r: i64) -> i64 { return (self as i64) + r; }
}

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}
impl i32 as Doubler { fn Double(self) -> i32 { return self * 2; } }

class Wrap(T: type) { var x: T; }
impl forall [T: Core.Copy] Wrap(T) as Doubler {
  fn Double(self) -> Wrap(T) { return {.x = self.x}; }
}

fn Twice[T: Doubler](x: T) -> T.Result { return x.Double(); }

fn Run() -> i32 {
  var a: A = {.v = 3};
  let p: A.(Iter.Pointer) = &a.v;
  Core.Print(*p);
  Core.Print(A.(Iter.N));
  Core.Print(B.(Iter.N));
  Core.Print((5 as i32).(Add2(i64).Op)(6 as i64) as i32);
  Core.Print(Twice(21 as i32));
  let w: Wrap(i32) = {.x = 9};
  Core.Print(Twice(w).x);
  return 0;
}
