// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL lowering stops at the default value, because it isn't evaluated for the specific of a generic function that calls the function of a library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   202
//
// The default value of a function in a generic interface can depend on the
// parameter of the interface. A generic function that calls it gets the value of
// its own specific, also if the interface is in a library.

import Core library "io";
import library "scaled";

fn Call[N: HasValue, T: Scaled(N)](unused n: N, x: T) -> i32 {
  return x.(Scaled(N).F)();
}

fn Run() {
  let a: Box(One) = {.n = 100};
  let b: Box(Two) = {.n = 200};
  Core.Print(Call({} as One, a));
  Core.Print(Call({} as Two, b));
}
