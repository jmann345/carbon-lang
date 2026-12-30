// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   112
//   -12
//   0
//   123
//   -23
//   238
//   -24
//   -14
//   112
//   -12
//   0
//
// Two arguments of one call select the first owner, neither, the second,
// then both. Observe counts the owners still alive at the call. The last
// iteration repeats the first after an entirely skipped statement.

import Core library "io";

var live: i32 = 0;

class Object {
  var id: i32;
  fn Get(self) -> i32 { return self.id; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      live -= 1;
      Core.Print(-self.id);
    }
  }
}

fn Make(id: i32) -> Object {
  live += 1;
  return {.id = id};
}
fn Observe(a: i32, b: i32) -> i32 { return 100 * live + a + b; }

fn Pack[template T: type](offset: T, ... each k: i32) {
  ... if (each k >= 0) {
    Core.Print(Observe(
        if (each k == 1) or (each k == 3)
        then Make(10 + each k + offset).Get() else 0,
        if each k >= 2 then Make(20 + each k + offset).Get() else 0));
  }
}

fn Run() -> i32 {
  Pack(1 as i32, 1, 0, 2, 3, -1, 1);
  Core.Print(live);
  return 0;
}
