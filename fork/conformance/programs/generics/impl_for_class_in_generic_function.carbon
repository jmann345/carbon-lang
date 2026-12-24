// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a generic function that has an `impl` for a class declared in it is called
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// "Orphan rule" in docs/design/generics/details.md has such an `impl`.

import Core library "io";

interface HasId {
  fn Id() -> i32;
}

fn IdOfLocal(generic T: type) -> i32 {
  class Local {}
  impl Local as HasId {
    fn Id() -> i32 { return 3; }
  }
  return Local.(HasId.Id)();
}

fn Run() {
  Core.Print(IdOfLocal(i32));
}
