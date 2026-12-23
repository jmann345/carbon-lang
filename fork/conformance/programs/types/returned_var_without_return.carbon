// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH a `returned var` is not destroyed when its scope ends without a `return var`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -2
//   3
//   -3
//   4
//   -4
//
// Control leaves the scope of a `returned var` without a `return var`, so the
// object is not the result of the function. It is destroyed like any other local
// variable (docs/design/control_flow/return.md, "`returned var`").

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(leave: bool) -> Item {
  if (leave) {
    returned var item: Item = {.id = 2};
  }
  return {.id = 3};
}

fn MakeReturned() -> Item {
  returned var item: Item = {.id = 4};
  return var;
}

fn Print(item: Item) { Core.Print(item.id); }

fn Run() -> i32 {
  Print(Make(true));
  Print(MakeReturned());
  return 0;
}
