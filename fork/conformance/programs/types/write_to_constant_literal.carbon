// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: RUN-FAIL an object made with `as` from constant elements is in read-only memory, so a write to it crashes, or is lost with optimization
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   -4
//   3
//   -3
//   6
//   -6
//   5
//   -5
//
// The object that `as` makes from a literal is a temporary, which a `ref self`
// method and the destructor can write to (docs/design/values.md, "Ephemeral
// entry points for reference expressions"), also if all its fields are constant.
// The same in a template and with the types written in.

import Core library "io";

class Counter {
  var n: i32;
  fn Increment(ref self) -> i32 {
    self.n += 1;
    return self.n;
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      self.n = -self.n;
      Core.Print(self.n);
    }
  }
}

fn Get(counter: Counter) -> i32 { return counter.n; }

fn InTemplate(template N: i32) {
  Core.Print(({.n = N} as Counter).Increment());
  Core.Print(Get({.n = N} as Counter));
}

fn Run() -> i32 {
  InTemplate(3);
  Core.Print(({.n = 5} as Counter).Increment());
  Core.Print(Get({.n = 5} as Counter));
  return 0;
}
