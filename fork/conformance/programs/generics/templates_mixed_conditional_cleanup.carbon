// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//   13
//   -3
//   -1
//   2
//   3
//   23
//   -3
//   -2
//   0
//
// The inner selection is known while checking the template. The second call
// depends on the maker. The two arguments have the same lifetime even though
// the checker sees their construction at different times.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
class Maker {
  fn Make(id: i32) -> Object { return package.Make(id); }
}

fn Read(x: Object) -> i32 { return x.id; }
fn Pair(x: i32, y: i32) -> i32 { return x * 10 + y; }

fn Check[template T: type](unused maker: T, skip: bool, first: bool) {
  Core.Print(if skip then 0
             else Pair(if first then Read(Make(1)) else Read(Make(2)),
                       Read(T.Make(3))));
}

fn Run() {
  let maker: Maker = {};
  Check(maker, false, true);
  Check(maker, false, false);
  Check(maker, true, true);
}
