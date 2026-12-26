// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   9
//
// docs/design/declaring_entities.md: a function of a generic class can be
// defined outside of the class, which repeats the parameters of the class. The
// library defines such functions of a class with three parameters, one of them
// a value; this file only calls them.

import Core library "io";
import library "many";

fn Run() -> i32 {
  var x: bool = true;
  var y: i64 = 0;
  Core.Print(Many(i32, bool, 7).Count());
  var m: Many(bool, i64, 8) = {.a = &x, .b = &y};
  Core.Print(m.Next());
  return 0;
}
