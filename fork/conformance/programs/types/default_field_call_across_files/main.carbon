// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL a literal that leaves out a field whose default is not a constant reports the semantics TODO "field initializer is not constant", in another library as in the same file
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//
// A field that a literal leaves out has its default value (docs/design/classes.md,
// "Defaults"). Here the default of a class of a library is a function call, so
// it is not a constant.

import Core library "io";
import library "defaults";

fn Run() -> i32 {
  var h: Holder = {.a = 2};
  Core.Print(h.a + h.b);
  return 0;
}
