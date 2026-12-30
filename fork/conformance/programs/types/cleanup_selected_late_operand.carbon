// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the selected by-copy source loses its destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   102
//   -2
//   -50
//   -1
//   80
//   1
//   3
//   103
//   -3
//   -50
//   -1
//   80
//   0
//   80
//   104
//   4
//   6
//   406
//   -6
//   -4
//   -104
//   90
//   0
//   90
//
// The first argument is converted after checking the nested conditional but
// finishes before it runs. The var argument owns Packet's field. In Pair the
// caller owns both the source and its conversion. Each selected object lives
// through Core.Print.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}
fn Make(id: i32) -> Token {
  Core.Print(id);
  return (id + 0) as Token;
}

class Packet {
  var item: Token;
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(-50); } }
}
fn MakePacket() -> Packet { return {.item = Make(1)}; }
fn Use(var packet: Packet, other: Token) -> i32 {
  return (packet.item as i32) * 100 + (other as i32);
}
fn WithPacket(outer: bool, inner: bool) {
  Core.Print(if outer then Use(MakePacket(), if inner then Make(2) else Make(3))
             else 0);
  Core.Print(80);
}

class Source {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(100 + self.id)); }
  }
}
fn Start() -> Source {
  Core.Print(104);
  return {.id = 4};
}
impl Source as Core.ImplicitAs(Token) {
  fn Convert(self) -> Token { return Make(self.id); }
}
fn Pair(x: Token, y: Token) -> i32 {
  return (x as i32) * 100 + (y as i32);
}
fn WithConversion(outer: bool, inner: bool) {
  Core.Print(if outer then Pair(Start(), if inner then Make(5) else Make(6))
             else 0);
  Core.Print(90);
}

fn Run() {
  WithPacket(true, true);
  WithPacket(true, false);
  WithPacket(false, true);
  WithConversion(true, false);
  WithConversion(false, true);
}
