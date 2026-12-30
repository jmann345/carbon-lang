// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   406
//   409
//   1
//   407
//   0
//
// Only the right operand depends on a checked argument. Its witnesses
// also enter the generated comparison's name through EqWith(Units).

import Core library "io";
import library "values";

fn Run() {
  let x: Plain = {.a = {.code = 6}, .b = {.code = 9}};
  let same: Units = {.a = {.n = 6}, .b = {.n = 9}};
  let first_differs: Units = {.a = {.n = 7}, .b = {.n = 9}};
  Core.Print(if Labels.Same(x, same) then 1 else 0);
  Core.Print(if Labels.Same(x, first_differs) then 1 else 0);
}
