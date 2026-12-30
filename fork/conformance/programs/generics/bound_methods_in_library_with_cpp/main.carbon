// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   22
//   31
//   17
//   21
//
// Both methods in Combine bind a receiver in the imported generic.
// Swapping the readings and varying the factor distinguishes the two
// receivers and both specifics of AddScaled.

import Core library "io";
import library "readings";

fn Run() -> i32 {
  let a: Reading = {.n = 4};
  let b: Reading = {.n = 9};
  Core.Print(Combine(2, a, b));
  Core.Print(Combine(3, a, b));
  Core.Print(Combine(2, b, a));
  Core.Print(Combine(3, b, a));
  return 0;
}
