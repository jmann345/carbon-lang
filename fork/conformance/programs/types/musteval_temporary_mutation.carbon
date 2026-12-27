// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH the write through the selected pointer misses the original receiver
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   5
//   6
//   6
//   6
//   5
//
// The two objects start equal. The selected object's destructor must see
// the write. The argument is destroyed before the receiver.

import Core library "io";

class Counter {
  var n: i32;

  musteval fn Address(ref self) -> Counter* { return &self; }

  musteval fn Select(ref self, other: Counter*, take_self: bool) -> Counter* {
    if (take_self) { return &self; }
    return other;
  }

  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.n); }
  }
}

fn Increment(p: Counter*) -> i32 {
  p->n += 1;
  return p->n;
}

fn Run() {
  Core.Print(Increment(({.n = 5} as Counter).Select(
      ({.n = 5} as Counter).Address(), true)));
  Core.Print(Increment(({.n = 5} as Counter).Select(
      ({.n = 5} as Counter).Address(), false)));
}
