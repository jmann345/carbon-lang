// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   -7
//   10
//   20
//   -7
//   -7
//   30

import Core library "io";

class Local { var n: i32; }

impl Local* as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self->n)); }
}

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }

fn Plain(p: Local*) {
  var owned: Local* = p;
  Core.Print(owned->n);
}

fn Wrapped(p: Local*) {
  var a: Slot(Local*) = Slot(Local*).Full(p);
  var unused b: Slot(Local*) = a;
  var unused empty: Slot(Local*) = Slot(Local*).Empty;
  Core.Print(20);
}

fn Run() -> i32 {
  var local: Local = {.n = 7};
  Plain(&local);
  Core.Print(10);
  Wrapped(&local);
  Core.Print(30);
  return 0;
}
