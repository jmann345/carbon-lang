// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the checker aborts while determining whether a constant in this specialization is symbolic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//
// The pointer result is copied through a generic return.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

musteval fn Identity[T: Core.Copy](x: T) -> T { return x; }

fn Run() { Core.Print(Identity(({.n = 8} as Item).Address())->n); }
