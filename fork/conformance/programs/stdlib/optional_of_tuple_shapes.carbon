// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   13
//   5
//
// Copies of optional tuples hold copies of their elements: a one-element tuple
// nested in another, one of `i32`, one with a class and an `i32`, and an empty
// optional of a one-element tuple of a class.

import Core library "io";

class Item {
  var id: i32;
  var weight: i64;
  impl as Core.Copy {
    fn Op(self) -> Item { return {.id = self.id, .weight = self.weight}; }
  }
}

fn Run() -> i32 {
  var b: Core.Optional(((Item,),)) =
      Core.Optional(((Item,),)).Some((({.id = 2, .weight = 3},),));
  var b2: Core.Optional(((Item,),)) = b;
  Core.Print(b2.Get().0.0.id);
  var c: Core.Optional((i32,)) = Core.Optional((i32,)).Some((3,));
  var c2: Core.Optional((i32,)) = c;
  Core.Print(c2.Get().0);
  var d: Core.Optional((Item, i32)) =
      Core.Optional((Item, i32)).Some(({.id = 4, .weight = 0}, 9));
  var d2: Core.Optional((Item, i32)) = d;
  Core.Print(d2.Get().0.id + d2.Get().1);
  var e: Core.Optional((Item,)) = Core.Optional((Item,)).None();
  var e2: Core.Optional((Item,)) = e;
  if (not e2.HasValue()) { Core.Print(5); }
  return 0;
}
