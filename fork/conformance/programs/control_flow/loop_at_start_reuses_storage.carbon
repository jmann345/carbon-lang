// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3000000
//
// A function that starts with a loop has the storage of the loop's variables
// once, and not once more for each iteration. Otherwise this runs out of stack.

import Core library "io";

var calls: i32 = 0;

fn Next() -> i32 {
  ++calls;
  return calls;
}

fn CountTo(limit: i32) {
  while (true) {
    var values: array(i32, 8) = (0, 0, 0, 0, 0, 0, 0, 0);
    values[0] += Next();
    if (values[0] == limit) {
      return;
    }
  }
}

fn Nested() {
  while (true) {
    while (calls < 3000000) {
      var values: array(i32, 8) = (0, 0, 0, 0, 0, 0, 0, 0);
      values[7] = Next();
    }
    return;
  }
}

fn Run() {
  CountTo(2000000);
  Nested();
  Core.Print(calls);
}
