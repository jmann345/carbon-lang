// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH an expanded statement skips the destructor of a discarded adapter passed by copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -11
//   -1
//   2
//   -12
//   -2
//
// Each iteration discards a Token returned by value. It should be destroyed
// before the Object made to supply its argument.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}
fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(x: Object) -> i32 { return x.id; }
fn Produce(n: i32) -> Token {
  Core.Print(n);
  return (n + 10) as Token;
}
fn Pack[template T: type](offset: T, ... each id: i32) {
  ... Produce(Read(Make(each id + offset)));
}
fn Run() -> i32 {
  Pack(0 as i32, 1, 2);
  return 0;
}
