// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   -6
//   5
//   -5
//   -4
//   4
//   -9
//   9
//   -9
//   9
//
// The methods that write to a temporary object are defined in another file than
// the one that makes the object from constants, so no optimization can replace
// the calls by their results. The object is made by this file, and by a generic
// function of the library that this file uses with two arguments.

import Core library "io";
import library "counter";

fn Run() {
  Core.Print(({.n = 5} as Counter).Increment());
  Core.Print(({.n = 5} as Counter).Get());
  Core.Print(IncrementFrom(3));
  Core.Print(IncrementFrom(8));
  Core.Print(IncrementFrom(8));
}
