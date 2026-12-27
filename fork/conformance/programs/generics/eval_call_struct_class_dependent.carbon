// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   -4
//   14
//   10
//   3
//   4
//
// A checked generic calls `eval fn`s that return a struct and a class, with
// associated constants of its parameter as arguments. Each specific gets the
// values computed from its own constants.

import Core library "io";

eval fn Fields(n: i32, m: i32) -> {.a: i32, .b: i32} {
  return {.a = n * m, .b = n - m};
}

class Box { var v: i32; var w: i32; }
eval fn MakeBox(n: i32) -> Box { return {.v = n, .w = n * 2}; }

interface HasNumber { let Number: i32; let Other: i32; }

class Three { extend impl as HasNumber where .Number = 3 and .Other = 7 {} }
class Five { extend impl as HasNumber where .Number = 5 and .Other = 2 {} }

fn Show[T: HasNumber](unused x: T) {
  Core.Print(Fields(T.Number, T.Other).a);
  Core.Print(Fields(T.Number, T.Other).b);
  Core.Print(MakeBox(T.Other).w);
}

fn Run() -> i32 {
  Show({} as Three);
  Show({} as Five);
  return 0;
}
