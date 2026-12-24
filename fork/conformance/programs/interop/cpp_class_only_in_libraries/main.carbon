// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   6
//   18
//
// Two libraries declare the same C++ class. A third library and this file do not,
// and get it from both. For them, it is one class too.

import Core library "io";
import Cpp;
import library "cart";
import library "make";
import library "price";

fn Run() -> i32 {
  Core.Print(PriceOf(Make()));
  Core.Print(PriceOfOne());
  Core.Print(PriceOf(Add(Make(), 3).item) * Add(Make(), 3).count);
  return 0;
}
