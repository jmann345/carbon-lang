// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   3
//   102
//   -202
//   -3
//   7
//   101
//   -201
//   17
//   17
//   4
//   102
//   -202
//   -4
//   17
//   17
//   -17
//
// A fresh Item lives through Observe. The discarded Token dies first.
// On zero, Observe changes the caller's Item through its original address.
// A negative input skips both operations. The caller owns its Item until
// the end of Run.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

var live: i32 = 0;

class Item {
  var id: i32;
  fn Address(ref self) -> Item* { return &self; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.id);
      live -= 1;
    }
  }
}

fn Make(id: i32) -> Item {
  Core.Print(id);
  live += 1;
  return {.id = id};
}

fn Observe(item: Item*, fresh: bool) -> Token {
  if (not fresh) { item->id += 10; }
  Core.Print(100 + live);
  return (200 + live) as Token;
}

fn Pack(named: Item*, ... each n: i32) {
  alias visit = fn (source: Item*, id: i32) {
    if (id >= 0) {
      Observe(if id > 0 then Make(id).Address() else source, id > 0);
    }
    Core.Print(source->id);
  };
  ... visit(named, each n);
}

fn Run() {
  var named: Item = Make(7);
  Pack(&named, 3, 0, -1, 4);
  Core.Print(named.id);
}
