// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1222
//   -22
//   -12
//   1108
//   -11
//   824
//   -24
//   808
//   1222
//   -22
//   -12
//   90
//   -8
//
// The two arguments create objects independently. The expansion visits
// both, left only, a skipped statement, right only, neither, then both
// again. Each statement must finish its own cleanups before the next.

import Core library "io";

class Object {
  var id: i32;
  fn Read(self) -> i32 { return self.id; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object { return {.id = id}; }
fn Pair(a: i32, b: i32) { Core.Print((100 * a) + b); }

fn Pack[template T: type](x: T, named: Object, ... each k: i32) {
  ... if (each k >= 0) {
    Pair(if each k >= 2 then named.id else Make(each k + x + 10).Read(),
         if (each k % 2) == 0 then named.id else Make(each k + x + 20).Read());
  }
}

fn Run() -> i32 {
  var named: Object = {.id = 8};
  Pack(1 as i32, named, 1, 0, -1, 3, 2, 1);
  Core.Print(90);
  return 0;
}
