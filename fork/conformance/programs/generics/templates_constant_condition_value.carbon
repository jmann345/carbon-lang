// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   5
//   3
//   5
//   1
//   0
//
// An `if` expression or `and` with a constant condition has the value of the
// chosen operand. In a template, that is a constant in each instantiation when
// the operand is, such as the result of an `eval fn` call on an associated
// constant (docs/design/metaprogramming.md), so it can be an array bound. In
// a checked generic, it is a constant in each specific.

import Core library "io";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n - 1); }

interface HasNumber { let N: i32; }
impl i32 as HasNumber where .N = 3 {}
impl i16 as HasNumber where .N = 5 {}

fn Plain[template T: HasNumber](unused x: T) -> i32 {
  var unused a: array(i32, Pair(T.N).0);
  return T.N;
}

fn Chosen[template T: HasNumber](unused x: T) -> i32 {
  var unused a: array(i32, if true then Pair(T.N).0 else 1);
  return T.N;
}

fn Checked(generic B: bool) -> i32 { return if true and B then 1 else 0; }

fn Run() -> i32 {
  Core.Print(Plain(0 as i32));
  Core.Print(Plain(0 as i16));
  Core.Print(Chosen(0 as i32));
  Core.Print(Chosen(0 as i16));
  Core.Print(Checked(true));
  Core.Print(Checked(false));
  return 0;
}
