// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// KNOWN-FAIL: COMPILE-FAIL a function of an interface in an impl file is taken for a declaration without its definition
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//
// An impl file can declare an interface that no other file can see, and
// implement it for a class of the API file ("Access" in
// docs/design/generics/details.md).

import Core library "io";
import library "shapes";

fn Run() {
  Core.Print(Perimeter({.side = 3}));
}
