// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when an optional tuple with one element of a class type is copied
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A copy of an optional holds a copy of its element.

import Core library "io";

class Item {
  var id: i32;
  var weight: i64;
  impl as Core.Copy {
    fn Op(self) -> Item { return {.id = self.id, .weight = self.weight}; }
  }
}

fn Run() -> i32 {
  var first: Core.Optional((Item,)) =
      Core.Optional((Item,)).Some(({.id = 5, .weight = 1},));
  var second: Core.Optional((Item,)) = first;
  Core.Print(second.Get().0.id);
  return 0;
}
