// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   300
//   201
//   101
//   3
//   300
//   202
//   102
//   2
//   300
//   204
//   104
//   7
//   11
//   300
//   205
//   105
//
// An object of type `partial Adapter` runs the destructors of an `Adapter`: its
// own, that of the adapted class, and those of the fields. An object that becomes
// complete, as the field `base`, runs each of them once.

import Core library "io";
base class Part {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(100 + self.n); } }
}
base class Shape {
  var part: Part;
  virtual fn Get(self) -> i32 { return self.part.n; }
  fn Make(n: i32) -> partial Self { return {.part = {.n = n}}; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(200 + self.part.n); } }
}
base class Adapter {
  adapt Shape;
  fn Make(n: i32) -> partial Self { return Shape.Make(n) as (partial Self); }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(300); } }
}
class On { extend base: Adapter; var k: i32; }
fn Fail(n: i32) -> Core.Result(i32, i32) { return Core.Result(i32, i32).Failure(n); }
fn Use(unused a: partial Adapter, n: i32) -> i32 { return n; }
fn Early() -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Success(Use(Adapter.Make(4), Fail(7)?));
}
fn InVar() {
  var a: partial Adapter = Adapter.Make(1);
  Core.Print(1);
}
fn InTuple() {
  var t: (partial Adapter, i32) = (Adapter.Make(2), 3);
  Core.Print(t.1);
}
fn InBase() {
  var o: On = {.base = Adapter.Make(5), .k = 6};
  Core.Print((o.base as Shape).Get() + o.k);
}
fn Run() {
  InVar();
  InTuple();
  Core.Print(2);
  match (Early()) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: i32) => { Core.Print(e); }
  }
  InBase();
}
