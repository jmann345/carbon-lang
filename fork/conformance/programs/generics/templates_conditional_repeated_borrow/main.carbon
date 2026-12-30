// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   121
//   12
//   -2
//   -1
//
// Three results of the same specific refer to the caller's two objects.
// Keep all three bindings alive across the last call. A shared result slot
// would lose the middle selection. Only the caller destroys the objects.

import Core library "io";
import library "tickets";

fn Run() -> i32 {
  var a: Ticket = {.id = 1};
  var b: Ticket = {.id = 2};
  let left: Ticket = Select(true, a, b);
  let right: Ticket = Select(false, a, b);
  let again: Ticket = Select(true, a, b);
  Core.Print(100 * left.id + 10 * right.id + again.id);
  Core.Print(10 * a.id + b.id);
  return 0;
}
