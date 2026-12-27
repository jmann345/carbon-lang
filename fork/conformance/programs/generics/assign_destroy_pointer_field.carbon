// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -7
//   8
//   23
//   -8
//
// The type of the pointer varies. Its representation is fixed. The right
// operand must have read the old tag before the destructor changes it.

import Core library "io";

class Entry(T: type) {
  var p: T*;
  var tag: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.tag);
      self.tag = 99;
    }
  }
}

fn Retarget[T: type](dst: Entry(T)*, next: T*) {
  *dst = {.p = next, .tag = dst->tag + 1};
}

fn Run() -> i32 {
  var x: i32 = 11;
  var y: i32 = 23;
  var e: Entry(i32) = {.p = &x, .tag = 7};
  Retarget(&e, &y);
  Core.Print(e.tag);
  Core.Print(*e.p);
  return 0;
}
