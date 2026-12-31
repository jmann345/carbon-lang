// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: COMPILE-FAIL a literal pattern in an imported generic function cannot be loaded
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// The only payload type is i32. The provider never constructs a var binding.

import Core library "io";
import Selector;

fn Run() {
  var item: Selector.Slot(i32) = Selector.Slot(i32).Empty;
  var first: (Selector.Slot(i32), i32) = (item, 0);
  var second: (Selector.Slot(i32), i32) = (item, 1);
  Core.Print(Selector.Select(first));
  Core.Print(Selector.Select(second));
}
