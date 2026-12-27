// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   123
//
// Casting a live object to a view of its storage and back leaves the
// original object alive.

import Core library "io";

class Digit {
  adapt i32;
  impl as Core.AssignWith(i32) {
    fn Op(ref self, n: i32) { self as i32 = (self as i32) * 10 + n; }
  }
}

impl Digit as Core.Copy { fn Op(self) -> Self = "primitive_copy"; }

fn Set[template T: type](ref dst: T, n: i32) {
  (dst unsafe as Core.MaybeUnformed(T)) unsafe as T = n;
}

fn Run() {
  var a: Digit = (1 as i32) as Digit;
  (a unsafe as Core.MaybeUnformed(Digit)) unsafe as Digit = 2 as i32;
  Core.Print(a as i32);
  Set(ref a, 3);
  Core.Print(a as i32);
}
