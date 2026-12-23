// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL a class that is generic or in a generic cannot have a `static var`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//   1
//   1
//   2
//   1
//
// Files that use the same specific of a generic class use the same static member
// variable, which is initialized once, and other specifics have others
// (docs/design/classes.md, "Static member variables").

import Core library "io";
import library "counter";
import library "other";

fn Run() -> i32 {
  Core.Print(Counter(i32).n);
  Core.Print(Counter(i64).n);
  SetInCounter(1);
  Core.Print(Counter(i32).n);
  Core.Print(GetInOther());
  SetInOther(2);
  Core.Print(Counter(i64).n);
  Core.Print(Counter(i32).n);
  return 0;
}
