// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   50
//   1
//   -1
//   -2
//
// The parameter of the `impl` has another type than that of the interface, so
// the call is to a synthetic function with the parameters of the interface. That
// function converts them, after all arguments of the call are evaluated.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
class Source { var id: i32; }
impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object { return Make(self.id); }
}

fn Read(unused x: Object, k: i32) -> i32 {
  Core.Print(k);
  return k;
}

interface I { fn F(self, s: Source, k: i32); }
class C {}
impl C as I {
  fn F(unused self, unused s: Object, unused k: i32) {}
}

fn Run() {
  let c: C = {};
  let one: Source = {.id = 1};
  c.(I.F)(one, Read(Make(2), 50));
}
