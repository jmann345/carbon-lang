// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   32
//   16
//   31
//   2
//   7
//   9
//
// The result of an `eval fn` call with constant arguments is a constant, and so
// are the elements of a tuple, struct or class result
// (docs/design/metaprogramming.md, "Compile-time evaluation in the 0.1
// toolchain"). Each of them is an array bound or an argument of a generic class
// here. `generics/templates_eval_call_elements` has the same calls in a
// template.

import Core library "io";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n - 1); }
eval fn Fields(n: i32) -> {.x: i32, .y: i32} { return {.x = n, .y = 1}; }
eval fn Sum(p: (i32, i32)) -> i32 { return 2 * p.0 + 10 * p.1 - 10; }

class OfInt(N: i32) { fn Get() -> i32 { return N; } }
class OfTuple(P: (i32, i32)) { fn Get() -> i32 { return 10 * P.0 + P.1; } }
class OfStruct(S: {.x: i32, .y: i32}) {
  fn Get() -> i32 { return 10 * S.x + S.y; }
}

base class Base { var n: i32; }
class Nested { extend base: Base; var pair: (i32, {.x: i32, .y: i32}); }
eval fn MakeNested(n: i32) -> Nested {
  return {.base = {.n = n}, .pair = (1, {.x = 2, .y = n + 2})};
}

fn Run() -> i32 {
  var a: array(i32, Pair(3).0) = (1, 2, 3);
  Core.Print(a[2]);
  Core.Print(OfTuple(Pair(3)).Get());
  Core.Print(OfInt(Sum(Pair(3))).Get());
  Core.Print(OfStruct(Fields(3)).Get());
  alias P = Pair(3);
  Core.Print(OfInt(P.1).Get());
  Core.Print(OfInt(MakeNested(7).n).Get());
  Core.Print(OfInt(MakeNested(7).pair.1.y).Get());
  return 0;
}
