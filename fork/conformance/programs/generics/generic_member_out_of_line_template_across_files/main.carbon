// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL a file can't call a function of a template class of a library if the library defines the function outside of the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// docs/design/declaring_entities.md: a function of a generic class can be
// defined outside of the class. The library defines such a function of a class
// with a template parameter; this file only calls it.

import Core library "io";
import library "templ";

fn Run() -> i32 {
  var n: i32 = 5;
  Core.Print(*Templ(i32).Id(&n));
  return 0;
}
