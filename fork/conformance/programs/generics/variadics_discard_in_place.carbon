// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   -2
//   3
//   -3
//   0
//   4
//   -4
//
// Make returns an in-place result of a concrete type. Discarding it in
// a statement expansion ends its lifetime before the next iteration.
// An empty pack constructs and destroys nothing.

import Core library "io";

class Item {
  var id: i32;
  var pad: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Item {
  Core.Print(id);
  return {.id = id, .pad = 0};
}

fn Emit(... each n: i32) {
  ... Make(each n);
}

fn Run() {
  Make(1);
  Emit(2, 3);
  Emit();
  Core.Print(0);
  Emit(4);
}
