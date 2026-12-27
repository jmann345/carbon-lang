// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: LINK-FAIL The caller references the imported musteval method Item.Address at run time.
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// Both temporaries are alive during Same. Each has its own address even
// when the method that returns it is defined in another library.

import Core library "io";
import library "item";

fn Same(p: Item*, q: Item*) -> i32 { return if p == q then 1 else 0; }

fn Run() {
  Core.Print(Same(({.n = 5} as Item).Address(),
                  ({.n = 5} as Item).Address()));
}
