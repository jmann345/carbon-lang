// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL checking an adapted slice looks up Copy for its storage struct before the declared implementation
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   71
//   6

import Core library "io";

class Node { var n: i32; }
class View { extend adapt Core.Slice(Node*); }
choice Packet { Read(value: View), Empty }

fn Before() {
  Packet as Core.Copy;
}

alias Record = {.ptr: Node**, .size: i64};
impl Record as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(71);
    return {.ptr = self.ptr, .size = self.size};
  }
}

fn Run() {
  Before();
  var n: Node = {.n = 6};
  var p: Node* = &n;
  var s: Core.Slice(Node*) = Core.Slice(Node*).UnsafeMake(&p, 1);
  var a: Packet = Packet.Read(s as View);
  var unused b: Packet = a;
  Core.Print(3);
  var r: Record = {.ptr = &p, .size = 1};
  var c: Record = r;
  Core.Print((*c.ptr)->n);
}
