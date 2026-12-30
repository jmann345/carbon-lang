// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   100
//   200
//   -3
//   -2
//   -1
//
// The arguments of a pack are converted before the argument that follows them.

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

fn Use(... each x: Object, unused last: Object, unused n: i32) {
  ... Core.Print(100 * each x.id);
}

fn Run() {
  let one: Source = {.id = 1};
  let two: Source = {.id = 2};
  let three: Source = {.id = 3};
  Use(one, two, three, 5);
}
