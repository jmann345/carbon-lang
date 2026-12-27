// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   127
//   27
//   137
//   37
//
// Only the final override is in this file. Importing C must preserve
// which of the two slots requires the argument conversion.

import Core library "io";
import library "shapes";

class D {
  extend base: C;
  override fn F(unused self, x: i32) -> i32 { return 30 + x; }
}

fn Run() {
  var c: C = {.base = {.base = {}}};
  var d: D = {.base = {.base = {.base = {}}}};
  Core.Print(ThroughA(&c));
  Core.Print(ThroughB(&c));
  Core.Print(ThroughA(&d));
  Core.Print(ThroughB(&d));
}
