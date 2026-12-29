// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if an impl in a generic function has the type of a lambda of this function as an argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// Each function has a type of its own (docs/design/functions.md, "Function types
// and values"), so an impl can be for it.

import Core library "io";

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

class Pair(T: type, U: type) {}

fn Make[T: type](unused x: T) -> i32 {
  let unnamed: auto = fn () {};
  class Local {}
  impl Pair(typeof(unnamed), Local) as HasValue {
    fn Value() -> i32 { return 3; }
  }
  return GetValue(Pair(typeof(unnamed), Local));
}

fn Run() { Core.Print(Make(1 as i32)); }
