// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the two impls collide during lowering
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2

import Core library "io";

class Left { interface I {} }
class Right { interface I {} }

class Wrap(T: type) {}
interface HasId { fn Id() -> i32; }

impl Wrap(Left.I) as HasId {
  fn Id() -> i32 { return 1; }
}
impl Wrap(Right.I) as HasId {
  fn Id() -> i32 { return 2; }
}

fn Run() {
  Core.Print(Wrap(Left.I).(HasId.Id)());
  Core.Print(Wrap(Right.I).(HasId.Id)());
}
