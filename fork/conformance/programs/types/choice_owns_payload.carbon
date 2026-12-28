// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   50000
//   1001
//   1002
//   -2
//   -1
//   1011
//   1012
//   30
//   50
//   -22
//   -21
//   -12
//   -11
//   50001
//   1003
//   -3
//   1013
//   21
//   31
//   -23
//   -13
//   50002
//   1004
//   -4
//   1014
//   14
//   24
//   -24
//   -14
//   50003
//   9
//   9
//   50004
//   0
//   0
//
// A choice owns the payload of its alternative (docs/design/ownership.md, rule
// 7): its copy copies each part of the payload, in order, and its destruction
// destroys each part, in the reverse order. An alternative without a payload, or
// with a number, does neither.

import Core library "io";

// Prints 1000 plus its number when it is copied, which adds 10, and the negative
// number when it is destroyed.
class Resource {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 1000);
      return {.n = self.n + 10};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

choice Item {
  Two(a: Resource, k: i32, b: Resource),
  InTuple(t: (Resource, i32)),
  InStruct(s: {.x: Resource, .y: str}),
  Number(n: i32),
  Nothing
}

fn Make(i: i32) -> Item {
  if (i == 0) { return Item.Two({.n = 1}, 7, {.n = 2}); }
  if (i == 1) { return Item.InTuple(({.n = 3} as Resource, 8)); }
  if (i == 2) { return Item.InStruct({.x = {.n = 4}, .y = "abc"}); }
  if (i == 3) { return Item.Number(9); }
  return Item.Nothing;
}

fn Show(item: Item) {
  match (item) {
    case .Two(a: Resource, k: i32, b: Resource) => { Core.Print(a.n + k + b.n); }
    case .InTuple(t: (Resource, i32)) => { Core.Print(t.0.n + t.1); }
    case .InStruct(s: {.x: Resource, .y: str}) => { Core.Print(s.x.n); }
    case .Number(n: i32) => { Core.Print(n); }
    case .Nothing => { Core.Print(0); }
  }
}

fn Run() {
  var i: i32 = 0;
  while (i < 5) {
    Core.Print(50000 + i);
    var first: Item = Make(i);
    var second: Item = first;
    Show(first);
    Show(second);
    ++i;
  }
}
