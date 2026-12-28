// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when it imports an interface that a generic class declares
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A generic class of another library declares an interface.

import Core library "io";
import library "lib";

fn Run() {
  Core.Print(Item.(Outer(i32).Named.Name)());
}
