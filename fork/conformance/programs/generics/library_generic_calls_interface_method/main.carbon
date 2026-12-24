// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A generic function of a library calls a method of an interface. The file that
// uses the generic doesn't name the types in the signature of the method.

import Core library "io";
import library "library";

fn Run() -> i32 {
  let d: Implementer = {.n = 3};
  Core.Print(CallGet(d));
  return 0;
}
