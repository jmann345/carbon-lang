// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL in a generic function, `for` over an `array(i32, N)` does not find the element type
// EXPECT-EXIT: 42
//
// A function generic over the length of an array loops over its elements, which
// have type `i32` whatever the length is: `array(T, N)` holds `N` values of
// type `T` (docs/design/README.md, "Arrays and buffers").

fn Sum[N: Core.IntLiteral](values: array(i32, N)) -> i32 {
  var sum: i32 = 0;
  for (value: i32 in values) { sum += value; }
  return sum;
}

fn Run() -> i32 {
  let two: array(i32, 2) = (10, 20);
  let three: array(i32, 3) = (3, 4, 5);
  return Sum(two) + Sum(three);
}
