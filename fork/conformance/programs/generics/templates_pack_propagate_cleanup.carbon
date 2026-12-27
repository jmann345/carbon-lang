// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH after a nested call succeeds, the first argument is destroyed before the second
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1222
//   -22
//   -12
//   -23
//   -13
//   0
//
// On the second iteration, `?` returns before `Use` can run. Destroy both
// the temporary read by `Find` and the pending first argument of `Use`.
// The third iteration must never start.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(x: Object) -> i32 { return x.id; }
fn Use(x: Object, k: i32) -> i32 { return x.id * 100 + k; }
fn Find(n: i32) -> Core.Optional(i32) {
  if (n < 23) { return Core.Optional(i32).Some(n); }
  return Core.Optional(i32).None();
}

fn Pack[template T: type](x: T, ... each id: i32) -> Core.Optional(i32) {
  ... if (each id > 0) {
    Core.Print(Use(Make(10 + each id + x),
                   Find(Read(Make(20 + each id + x)))?));
  }
  return Core.Optional(i32).Some(0);
}

fn Run() -> i32 {
  let r: Core.Optional(i32) = Pack(1 as i32, 1, 2, 3);
  if (r.HasValue()) { Core.Print(1); } else { Core.Print(0); }
  return 0;
}
