// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when it imports an impl of an interface that a generic function declares
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A generic function of another library declares an interface and implements it.

import Core library "io";
import library "a";

fn Run() {
  Core.Print(Get(i32));
}
