// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH the field write misses the original temporary, so the destructor sees its old value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   19
//   8
//
// The result points into a temporary. Changing the second member must reach
// that member of the original object without changing its first member.

import Core library "io";

class Item {
  var sentinel: i32;
  var n: i32;
  musteval fn Address(ref self) -> i32* { return &self.n; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(self.sentinel);
      Core.Print(self.n);
    }
  }
}

fn Update(p: i32*) -> i32 {
  *p += 1;
  return *p;
}

fn Run() {
  Core.Print(Update(({.sentinel = 19, .n = 7} as Item).Address()));
}
