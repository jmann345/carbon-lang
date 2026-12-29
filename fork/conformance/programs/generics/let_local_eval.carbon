// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// Evaluate Get during checking. Its local W supplies the array bound.

eval fn Get(n: i32) -> i32 {
  let generic W: i32 = 2;
  return W + n;
}

fn Run() -> i32 {
  var a: array(i32, Get(1));
  a[2] = 42;
  return a[2];
}
