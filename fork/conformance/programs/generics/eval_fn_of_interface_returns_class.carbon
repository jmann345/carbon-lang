// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes if a checked generic calls an `eval fn` of an interface that returns a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// An interface can declare an `eval fn` (docs/design/metaprogramming.md), and a
// checked generic can call it.

import Core library "io";

class Number { var n: i32; }

interface Maker { eval fn Make(n: i32) -> Number; }

class Source {}
impl Source as Maker { eval fn Make(n: i32) -> Number { return {.n = n}; } }

fn Print[T: Maker](unused source: T) {
  let number: Number = T.(Maker.Make)(7);
  Core.Print(number.n);
}

fn Run() -> i32 {
  let source: Source = {};
  Print(source);
  return 0;
}
