// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL in a method that takes `var self`, `self` cannot be changed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   2
//
// A method that takes `var self` has a copy of the object that it can change, and
// the object itself stays as it is (docs/design/values.md: a `var` pattern creates
// storage, and its name is a durable reference to it).

import Core library "io";

class Builder {
  impl as Core.Copy {
    fn Op(self) -> Self { return {.parts = self.parts}; }
  }
  var parts: i32;
  fn Finish(var self) -> i32 {
    self.parts += 1;
    return self.parts;
  }
}

fn Run() -> i32 {
  var builder: Builder = {.parts = 2};
  Core.Print(builder.Finish());
  Core.Print(builder.parts);
  return 0;
}
