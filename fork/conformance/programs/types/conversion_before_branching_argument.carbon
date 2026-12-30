// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   -3
//   -2
//   -1
//   50
//   4
//   5
//   -5
//   -4
//
// The first argument is converted before the next one is evaluated, also if that
// one branches. The same holds for the object of a method call. Make(2) is
// evaluated in the right operand of 'and'. Its result survives the call and
// is destroyed after the result of Make(3), which was initialized last.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  fn IsOdd(self) -> bool { return self.id % 2 != 0; }
  fn Use(unused self, unused other: Object, unused odd: bool) {}
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

class Source { var id: i32; }
impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object { return Make(self.id); }
}

fn Use(unused object: Object, unused odd: bool, unused n: i32) {}

fn Run() {
  let yes: bool = true;
  let one: Source = {.id = 1};
  Use(one, yes and not Make(2).IsOdd(), if Make(3).IsOdd() then 1 else 2);
  Core.Print(50);
  let five: Source = {.id = 5};
  Make(4).Use(five, yes and yes);
}
