// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on an element of the result of an `eval fn` with an argument that depends on a parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// A checked generic calls an `eval fn` that returns a tuple with an associated
// constant of its parameter, and uses the elements.

import Core library "io";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n + 1); }

interface HasNumber { let Number: i32; }

class Three { extend impl as HasNumber where .Number = 3 {} }

fn First[T: HasNumber](unused x: T) -> i32 { return Pair(T.Number).0; }
fn Second[T: HasNumber](unused x: T) -> i32 { return Pair(T.Number).1; }

fn Run() -> i32 {
  let three: Three = {};
  Core.Print(First(three));
  Core.Print(Second(three));
  return 0;
}
