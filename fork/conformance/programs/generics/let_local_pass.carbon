// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// The array and the parameter depend on the same declaration of W.

fn Pass(generic N: i32, p: array(i32, N)*) -> i32 {
  return (*p)[0] + N;
}

fn Run() -> i32 {
  let generic W: i32 = 2;
  var a: array(i32, W);
  a[0] = 40;
  return Pass(W, &a);
}
