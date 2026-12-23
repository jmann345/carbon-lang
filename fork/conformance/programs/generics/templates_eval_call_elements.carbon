// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   32
//   16
//   31
//   13
//   2
//   5
//   54
//   40
//   51
//   15
//   4
//
// In a template, the result of an `eval fn` call with arguments that are
// constant in each instantiation is a constant there, and so are the elements
// of a tuple or struct result (docs/design/metaprogramming.md, "Compile-time
// evaluation in the 0.1 toolchain"). `generics/eval_call_elements` has the same
// calls without a template.

import Core library "io";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n - 1); }
eval fn Fields(n: i32) -> {.x: i32, .y: i32} { return {.x = n, .y = 1}; }
eval fn Sum(p: (i32, i32)) -> i32 { return 2 * p.0 + 10 * p.1 - 10; }

class OfInt(N: i32) { fn Get() -> i32 { return N; } }
class OfTuple(P: (i32, i32)) { fn Get() -> i32 { return 10 * P.0 + P.1; } }
class OfStruct(S: {.x: i32, .y: i32}) {
  fn Get() -> i32 { return 10 * S.x + S.y; }
}

interface HasNumber { let N: i32; }
impl i32 as HasNumber where .N = 3 {}
impl i16 as HasNumber where .N = 5 {}

fn Print[template T: HasNumber](unused x: T) {
  var a: array(i32, Pair(T.N).0);
  for (i: i32 in Core.Range(T.N)) { a[i] = i + 1; }
  Core.Print(a[T.N - 1]);
  Core.Print(OfTuple(Pair(T.N)).Get());
  Core.Print(OfInt(Sum(Pair(T.N))).Get());
  Core.Print(OfStruct(Fields(T.N)).Get());
  Core.Print(OfInt(Fields(T.N).x + 10).Get());
  alias P = Pair(T.N);
  Core.Print(OfInt(P.1).Get());
}

fn Run() -> i32 {
  Print(0 as i32);
  Print(0 as i16);
  return 0;
}
