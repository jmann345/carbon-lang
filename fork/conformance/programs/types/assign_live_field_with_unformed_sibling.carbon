// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   203
//   204
//   205
//
// The first field is already live while the second slot is empty. Writes
// to the live field use AssignWith. The second slot stays empty throughout.

import Core library "io";

class Digit {
  var n: i32;
  impl as Core.UnformedInit {}
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 100}; }
  }
  impl as Core.AssignWith(Self) {
    fn Op(ref self, src: Self) { self.n = 200 + src.n; }
  }
}

class Pair {
  var active: Digit;
  var pending: Core.MaybeUnformed(Digit);
  impl as Core.UnformedInit {}
}

fn Set[T: Core.Assign](ref dst: T, src: T) { dst = src; }

fn SetMember[template T: type](ref dst: T, src: Digit) {
  dst.active = src;
}

fn Run() -> i32 {
  var p: Pair;
  p.active.n = 1;
  var src: Digit = {.n = 3};
  p.active = src;
  Core.Print(p.active.n);
  src.n = 4;
  Set(ref p.active, src);
  Core.Print(p.active.n);
  src.n = 5;
  SetMember(ref p, src);
  Core.Print(p.active.n);
  return 0;
}
