// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL checking the class does a lookup on its private storage struct and rejects a later impl for that struct
// EXPECT-EXIT: 42

class Item { var value: i32; }
class Holder { var item: Item; }

fn Probe() { Holder as Core.TrivialDestroy; }

impl {.item: Item} as Core.DestroyImpl {
  fn Op(ref unused self) {}
}

fn Run() -> i32 {
  Probe();
  return 42;
}
