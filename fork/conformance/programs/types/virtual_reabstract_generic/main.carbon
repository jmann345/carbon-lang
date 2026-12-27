// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   137
//   37
//   7
//   147
//   47
//   2
//
// Both inherited slots pass through Relay unchanged. Only the first one
// needs an argument conversion. Extra is unrelated to either slot.

import Core library "io";
import library "shapes";
import library "relay";

class D {
  extend base: Relay(i32);
  override fn F(unused self, x: i32) -> i32 { return 30 + x; }
  override fn Extra(unused self) -> i32 { return 7; }
}

class E {
  extend base: Relay(bool);
  override fn F(unused self, x: i32) -> i32 { return 40 + x; }
}

fn Run() {
  var d: D = {.base = {.base = {.base = {.base = {}}}}};
  var e: E = {.base = {.base = {.base = {.base = {}}}}};
  Core.Print(ThroughA(&d));
  Core.Print(ThroughB(&d));
  Core.Print(ThroughExtra(&d));
  Core.Print(ThroughABool(&e));
  Core.Print(ThroughBBool(&e));
  Core.Print(ThroughExtraBool(&e));
}
