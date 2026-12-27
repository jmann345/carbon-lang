// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH loading a pointer field in a musteval method loses the identity of the caller's temporary
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// Each Holder stores the address of a different live Item. Reading the
// pointer back through Get must preserve that distinction.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

class Holder {
  var p: Item*;
  musteval fn Get(ref self) -> Item* { return self.p; }
}

fn Same(p: Item*, q: Item*) -> i32 { return if p == q then 1 else 0; }

fn Run() {
  Core.Print(Same(
      ({.p = ({.n = 5} as Item).Address()} as Holder).Get(),
      ({.p = ({.n = 5} as Item).Address()} as Holder).Get()));
}
