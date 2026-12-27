// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the importer cannot use a generic function from another library whose body is resolved at each instantiation
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//
// Each instantiation of the imported generic compares two live objects.
// Their initializers are equal, but their addresses must be distinct.

import Core library "io";
import library "item";

fn Run() {
  Core.Print(Check(5));
  Core.Print(Check(7));
}
