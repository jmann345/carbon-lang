// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -50
//   1
//   -50
//   2
//   2
//   2
//   -50
//   1
//   -50
//   -50
//   3
//   -50
//   4
//   4
//   -50
//   5
//   -50
//   7
//   -60
//   6
//   -60
//   7
//
// The expressions in the payload of a pattern are evaluated only if the
// discriminant matched (docs/design/pattern_matching.md, "Evaluation order"). A
// temporary that one makes is destroyed once if it was evaluated, and otherwise
// not at all: in each form the discriminant can differ, the payload can differ,
// or both match.

import Core library "io";

class Owner { var n: i32; }
impl Owner as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
class TypeOwner { var t: type; }
impl TypeOwner as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(-1); } }

choice Item { Full(n: i32), Other(n: i32) }

fn If(var item: Item) {
  if (let .Full(0 + ({.n = 50} as Owner).n) = item) {
    Core.Print(1);
  } else {
    Core.Print(2);
  }
}

// The temporary is in the type of a binding.
fn IfType(var item: Item) {
  if (let .Full(n: ({.t = i32} as TypeOwner).t) = item) {
    Core.Print(n);
  } else {
    Core.Print(2);
  }
}

fn While(var item: Item) {
  while (let .Full(0 + ({.n = 50} as Owner).n) = item) {
    Core.Print(1);
    item = Item.Full(1);
  }
}

fn LetElse(var item: Item) -> i32 {
  let .Full(0 + ({.n = 50} as Owner).n) = item else { return 4; }
  return 3;
}

fn Match(var item: Item) {
  match (item) {
    case .Full(0 + ({.n = 50} as Owner).n) => { Core.Print(5); }
    case .Other(0 + ({.n = 60} as Owner).n) => { Core.Print(6); }
    default => { Core.Print(7); }
  }
}

fn Run() {
  If(Item.Full(50));
  If(Item.Full(4));
  If(Item.Other(4));
  IfType(Item.Other(4));
  While(Item.Full(50));
  While(Item.Other(4));
  Core.Print(LetElse(Item.Full(50)));
  Core.Print(LetElse(Item.Full(4)));
  Core.Print(LetElse(Item.Other(4)));
  Match(Item.Full(50));
  Match(Item.Full(4));
  Match(Item.Other(60));
  Match(Item.Other(4));
}
