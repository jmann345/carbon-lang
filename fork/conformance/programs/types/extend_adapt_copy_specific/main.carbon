// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   22
//   11
//
// Wrapper(N) inherits the Copy of Counter(N) from another library. The
// same Op declaration adds a different step in each specific. Calling the
// first one again checks that the two still use their own steps.

import Core library "io";
import library "counter";
import library "wrapper";

fn Dup[N: i32](x: Wrapper(N)) -> Wrapper(N) {
  return x.(Core.Copy.Op)();
}

fn Run() {
  let a: Counter(10) = {.n = 1};
  let b: Counter(20) = {.n = 2};
  Core.Print((Dup(a as Wrapper(10)) as Counter(10)).n);
  Core.Print((Dup(b as Wrapper(20)) as Counter(20)).n);
  Core.Print((Dup(a as Wrapper(10)) as Counter(10)).n);
}
