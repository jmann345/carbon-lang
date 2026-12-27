// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   28
//   4
//
// The library "outer" defines generic functions whose parameter and result
// types are classes nested in a generic class, one with parameters and one
// without. This file calls them with concrete types.

import Core library "io";
import library "outer";

fn Run() -> i32 {
  var a: Outer(i32).Inner(bool) = Outer(i32).Inner(bool).Make(28, true);
  var b: Outer(bool).Inner(i32) = Swap(a);
  Core.Print(b.u);
  let m: Outer(i32).Mid = {.t = 4};
  Core.Print(GetMid(m));
  return 0;
}
