// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file calls a function of a class nested in a generic class of a library, if the library defines the function outside of the classes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//
// docs/design/declaring_entities.md: a function of a generic class can be
// defined outside of the class, which repeats the parameters of each enclosing
// class. The library defines such a function; this file only calls it.

import Core library "io";
import library "outer";

fn Run() -> i32 {
  var n: i32 = 5;
  var m: i32 = 6;
  Core.Print(*Outer(i32).Inner(i32).Second(&n, &m).1);
  return 0;
}
