// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file uses a generic of a library that calls an `eval fn` returning a tuple with an argument that depends on a parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//
// The library "evlib" defines a generic that calls an `eval fn` with an
// associated constant of its parameter. This file makes a specific of it.

import Core library "io";
import library "evlib";

class Seven { extend impl as HasNumber where .Number = 7 {} }

fn Run() -> i32 {
  Core.Print(Second({} as Seven));
  return 0;
}
