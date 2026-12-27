// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH nested calls register temporaries in a different order from their initialization
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   21
//   31
//   41
//   73
//   -41
//   -31
//   -21
//   -11
//   12
//   22
//   32
//   42
//   76
//   -42
//   -32
//   -22
//   -12
//   13
//   23
//   33
//   43
//   79
//   -43
//   -33
//   -23
//   -13
//
// The first object is initialized before Read's argument but materialized
// later. Destroy it last. The result of Wrap must die before its argument.
// Check this both in a single statement and on successive pack iterations.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
fn Read(x: Object) -> i32 { return x.id; }
fn Wrap(x: Object) -> Object { return Make(x.id + 10); }
fn Sum(x: Object, y: i32, z: Object) -> i32 { return x.id + y + z.id; }

fn Once[template T: type](n: T) {
  Core.Print(Sum(Make(10 + n), Read(Make(20 + n)), Wrap(Make(30 + n))));
}

fn Pack[template T: type](n: T, ... each k: i32) {
  ... if (each k > 0) {
    Core.Print(Sum(Make(10 + each k + n), Read(Make(20 + each k + n)),
                   Wrap(Make(30 + each k + n))));
  }
}

fn Run() {
  Once(1 as i32);
  Pack(1 as i32, 1, 2);
}
