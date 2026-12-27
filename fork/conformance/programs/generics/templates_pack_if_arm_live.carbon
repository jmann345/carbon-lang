// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   23
//   23
//   34
//
// Both forms of the result of an `if` expression must stay live until the
// call that uses it, whether the result is a handle or the object itself.

import Core library "io";

var live: i32 = 0;

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) { live = 0; } }
  fn Get(self) -> i32 { return self.id; }
}
fn Make(id: i32) -> Object {
  live = id;
  return {.id = id};
}
fn Observe(n: i32) -> i32 { return if live == n then n else -1; }
fn Read(x: Object) -> i32 { return Observe(x.id); }

fn Pack[template T: type](x: T, ... each id: i32) {
  ... if (each id > 0) {
    Core.Print(Observe(if each id == 1 then Make(each id + x + 10).Get()
                       else Make(each id + x + 20).Get()));
    Core.Print(Read(if each id == 1 then Make(each id + x + 21)
                    else Make(each id + x + 31)));
  }
}

fn Run() -> i32 {
  Pack(1 as i32, 1, 2);
  return 0;
}
