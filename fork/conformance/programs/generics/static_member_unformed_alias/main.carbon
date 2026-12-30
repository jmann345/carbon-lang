// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   31
//   1
//   43
//
// Write through the imported alias and the direct name before reading
// either. The other specific has a different storage type.

import Core library "io";
import library "slot";

fn Run() {
  let p: i32* = &Current;
  *p = 19;
  Slot(i32).value = 31;
  Slot(bool).value = true;
  Core.Print(if p == &Slot(i32).value then 1 else 0);
  Core.Print(*p);
  Core.Print(if Slot(bool).value then 1 else 0);
  *p = 43;
  Core.Print(Slot(i32).value);
}
