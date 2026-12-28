// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: COMPILE-FAIL the checked addition demands Copy even with a viable const overload
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   141
//   151
//
// Both libraries instantiate the same checked addition. The library
// providing Copy links first. Neither call needs a mutable Offset.

import Core library "io";
import library "without_copy";
import library "with_copy";

fn Run() {
  Core.Print(WithoutCopy(20));
  Core.Print(WithCopy(30));
}
