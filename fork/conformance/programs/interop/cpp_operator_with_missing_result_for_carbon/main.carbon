// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL Carbon code that doesn't declare the C++ class of an operator's result can't use the operator
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//
// The operand has exactly the type of the second operator in `x.carbon`. Carbon
// must not convert it for the third one.

import Core library "io";
import library "x";
import Cpp library "<ctime>";

fn Run() -> i32 {
  let x: X = {};
  let none: Core.Optional(Cpp.tm*) = Core.Optional(Cpp.tm*).None();
  let unused sum: auto = x + none;
  return 0;
}
