// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two impls of one interface each have a class with the same name. A template
// that gets one of them as an argument is another specific than with the other.

import Core library "io";

interface Named {
  fn Name() -> i32;
}

fn Get(template T: type) -> i32 { return T.Get(); }

class Left {}
class Right {}

impl Left as Named {
  class Helper { fn Get() -> i32 { return 1; } }
  fn Name() -> i32 { return Get(Helper); }
}
impl Right as Named {
  class Helper { fn Get() -> i32 { return 2; } }
  fn Name() -> i32 { return Get(Helper); }
}

fn Run() {
  Core.Print(Left.(Named.Name)());
  Core.Print(Right.(Named.Name)());
}
