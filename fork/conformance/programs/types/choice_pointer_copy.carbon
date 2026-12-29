// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   7
//   107
//   7
//   10
//   107
//   20
//   107
//   30

import Core library "io";

class Local { var n: i32; }

// Returning self by value would ask for the very copy being defined.
private fn ReturnAddress(p: Local*) -> Local* = "primitive_copy";

impl Local* as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(100 + self->n);
    return ReturnAddress(self);
  }
}

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }

fn Use(p: Local*) {
  var by_op: Local* = p.(Core.Copy.Op)();
  Core.Print(by_op->n);
  var by_init: Local* = p;
  Core.Print(by_init->n);

  Core.Print(10);
  var a: Slot(Local*) = Slot(Local*).Full(p);
  Core.Print(20);
  var unused b: Slot(Local*) = a;
  Core.Print(30);
}

fn Run() -> i32 {
  var local: Local = {.n = 7};
  Use(&local);
  return 0;
}
