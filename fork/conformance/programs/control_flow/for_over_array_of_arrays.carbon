// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// KNOWN-FAIL: COMPILE-FAIL `for` over an array of arrays is rejected: an array type doesn't implement `Core.Copy`, which the element type of `Core.Iterate` requires
// EXPECT-EXIT: 10
//
// A `for` loop goes over the elements of an array, also when the elements are
// arrays (docs/design/control_flow/loops.md, "`for`"; docs/design/README.md,
// "Arrays and buffers").

fn Run() -> i32 {
  let m: array(array(i32, 2), 2) = ((1, 2), (3, 4));
  var sum: i32 = 0;
  for (row: array(i32, 2) in m) {
    for (x: i32 in row) { sum += x; }
  }
  return sum;
}
