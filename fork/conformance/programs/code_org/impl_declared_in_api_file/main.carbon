// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// KNOWN-FAIL: COMPILE-FAIL an `impl` that the API file declares has to be defined there too
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//
// "The declaration can be in the API file and the definition in an impl file"
// (docs/design/generics/details.md, "Declaring implementations"). For a class
// that is defined in the impl file it is the only form that the design allows.

import Core library "io";
import library "shapes";

fn AreaOf[T: HasArea](shape: T) -> i32 {
  return shape.Area();
}

fn Run() {
  Core.Print(AreaOf({.side = 3} as Square));
}
