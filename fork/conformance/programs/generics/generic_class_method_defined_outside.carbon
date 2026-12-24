// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on each call of a function of a generic class that is defined outside of the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//
// docs/design/declaring_entities.md: a function of a generic class can be
// defined outside of the class, as in `fn N.C(T: type).F(a: T) {}`, which repeats
// the parameters of the class.

import Core library "io";

class Holder(T: Core.Copy) {
  var value: T;
  fn Get(self) -> T;
  fn Same(value: T) -> T;
}

fn Holder(T: Core.Copy).Get(self) -> T { return self.value; }
fn Holder(T: Core.Copy).Same(value: T) -> T { return value; }

fn Run() -> i32 {
  var holder: Holder(i32) = {.value = 5};
  Core.Print(holder.Get());
  Core.Print(Holder(i32).Same(6));
  return 0;
}
