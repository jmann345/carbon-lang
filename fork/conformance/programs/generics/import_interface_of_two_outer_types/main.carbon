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
// Key takes its only type argument from Outer. A single class implements
// both interfaces. Calling the first again checks that it keeps its impl.

import Core library "io";
import library "outer";

class Item {}
impl Item as Outer(i32).Key {
  fn Id() -> i32 { return 7; }
}
impl Item as Outer(bool).Key {
  fn Id() -> i32 { return 8; }
}

fn Run() {
  Core.Print(Read(i32, Item));
  Core.Print(Read(bool, Item));
  Core.Print(Read(i32, Item));
}
