// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL Carbon code that doesn't declare the C++ class of an operator's result can't use the operator
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   300
//
// C++ can't tell the first two operators of `x.carbon` apart, so the missing type
// of the third one decides nothing there. The operand has exactly the type of
// the third one, and Carbon must not convert it for the fourth one.

import Core library "io";
import library "x";
import Cpp library "<ctime>";

fn Run() -> i32 {
  let x: X = {};
  var time: Cpp.tm = Cpp.tm.tm();
  var pointer: const (Cpp.tm*) = &time;
  let unused sum: auto = x + pointer;
  return 0;
}
