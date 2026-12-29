// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the checker aborts when an implementation that returns a new object is called through an interface that declares a value result; adapting it needs a design for how long the new object lives
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//
// A checked caller receives a value through an interface that declares one.
// The implementation returns a new object, which must live at least as long as
// the caller uses the value.

import Core library "io";

class Pair { var a: i32; var b: i32; }

interface Make { fn Get(self) -> val Pair; }

impl i32 as Make {
  fn Get(self) -> Pair { return {.a = self, .b = self + 1}; }
}

fn ReadA[T: Make](x: T) -> i32 { return x.(Make.Get)().a; }

fn Run() {
  Core.Print(ReadA(5 as i32));
  Core.Print((6 as i32).(Make.Get)().b);
}
