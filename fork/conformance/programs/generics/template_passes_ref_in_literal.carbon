// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL a tuple or struct literal with a dependent element is matched as a whole when the template is instantiated, so its `ref` element has nothing to bind to
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   6
//
// A `ref` element of a literal binds to its part of the pattern, also if another
// element depends on a template parameter.

import Core library "io";

class Number { var n: i32; }

fn AddTuple((ref to: i32, n: i32)) { to += n; }
fn AddStruct({.n = n: i32, .to = ref to: i32}) { to += n; }

fn Use[template T: type](number: T, ref sum: i32) {
  AddTuple((ref sum, number.n));
  Core.Print(sum);
  AddStruct({.n = number.n, .to = ref sum});
  Core.Print(sum);
}

fn Run() {
  let number: Number = {.n = 3};
  var sum: i32 = 0;
  Use(number, ref sum);
}
