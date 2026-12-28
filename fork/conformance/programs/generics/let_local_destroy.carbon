// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// Destruction uses each binding in reverse order of object construction.

class D(N: i32) { var p: i32*; }

impl forall [N: i32] D(N) as Core.DestroyImpl {
  fn Op(ref self) { *self.p = *self.p * 10 + N; }
}

fn Do(p: i32*) {
  let generic A: i32 = 4;
  let generic B: i32 = 2;
  var unused b: D(B) = {.p = p};
  var unused a: D(A) = {.p = p};
}

fn Run() -> i32 {
  var x: i32 = 0;
  Do(&x);
  return x;
}
