// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file names an interface in a generic class of another library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3

import Core library "io";
import library "classes";

class Local {}

impl Wrap(Outer(Local).Inner) as HasId {
  fn Id() -> i32 { return 3; }
}

fn Run() {
  Core.Print(Wrap(Outer(Local).Inner).(HasId.Id)());
}
