// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL the compiler can't import a default value that is the address of a global variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   77
//
// A function of another library has the address of a variable of that library as
// its default value.

import Core library "io";
import library "lib";

fn Run() {
  Core.Print(Read());
}
