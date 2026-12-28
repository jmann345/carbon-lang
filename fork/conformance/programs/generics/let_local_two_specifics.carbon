// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// The local W is always 2. Seed is a different checked parameter in each
// specific, so the calls must return 4 and 2 in that order.

fn Pass(generic N: i32, p: array(i32, N)*) -> i32 {
  return (*p)[0] + N;
}

fn Read(generic Seed: i32) -> i32 {
  let generic W: i32 = 2;
  var a: array(i32, W);
  a[0] = Seed;
  return Pass(W, &a);
}

fn Run() -> i32 { return Read(2) * 10 + Read(0); }
