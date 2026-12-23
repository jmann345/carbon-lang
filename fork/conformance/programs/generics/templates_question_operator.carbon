// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH in a template, the statement that uses the result of `?` on an operand that depends on a parameter vanishes without an error
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   1
//   -1
//
// `Even(x)?` gives the value of the optional, or returns an empty one from the
// function, in a template as in other code.

import Core library "io";

fn Even(x: i32) -> Core.Optional(i32) {
  if (x % 2 == 0) { return Core.Optional(i32).Some(x / 2); }
  return Core.Optional(i32).None();
}

fn Show[template T: type](x: T) -> Core.Optional(i32) {
  Core.Print(Even(x)?);
  return Core.Optional(i32).Some(1);
}

fn Print(o: Core.Optional(i32)) {
  if (o.HasValue()) { Core.Print(o.Get()); } else { Core.Print(-1); }
}

fn Run() -> i32 {
  Print(Show(14 as i32));
  Print(Show(15 as i32));
  return 0;
}
