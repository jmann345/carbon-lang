// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   7
//
// HasKey takes its only type argument from Outer. Each class implements
// exactly the interface required by the corresponding constraint.

import Core library "io";
import library "outer";

class First {}
class Second {}
impl First as Key(i32) {
  fn Id() -> i32 { return 7; }
}
impl Second as Key(bool) {
  fn Id() -> i32 { return 8; }
}

fn Run() {
  Core.Print(Read(i32, First));
  Core.Print(Read(bool, Second));
  Core.Print(Read(i32, First));
}
