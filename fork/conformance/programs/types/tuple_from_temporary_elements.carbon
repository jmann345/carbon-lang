// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   73
//   53
//   620
//   19
//   34
//   5
//   58
//
// A tuple, struct or array is made from the fields of temporary objects whose
// value is a constant. A field of an ephemeral reference is an ephemeral
// reference (docs/design/values.md, "Ephemeral reference expressions"), so its
// value is read when the literal is converted.

import Core library "io";

class Point {
  var x: i32;
  var y: i64;
}

let at_file_scope: (i32, i32) = (({.x = 7, .y = 1} as Point).x, 3);
var global: Point = {.x = 40, .y = 41};

fn Tuple() -> i32 {
  var t: (i32, i32) = (({.x = 5, .y = 6} as Point).x, 3);
  return t.0 * 10 + t.1;
}

fn Nested() -> i32 {
  var t: ((i32, i64), i32) =
      ((({.x = 5, .y = 6} as Point).x, ({.x = 7, .y = 8} as Point).y),
       global.x);
  return t.0.0 * 100 + (t.0.1 as i32) * 10 + t.1;
}

fn Struct() -> i32 {
  var s: {.a: i32, .b: i32} = {.a = ({.x = 1, .y = 2} as Point).x, .b = 9};
  return s.a * 10 + s.b;
}

fn Array() -> i32 {
  var a: array(i32, 2) = (({.x = 3, .y = 2} as Point).x, 4);
  return a[0] * 10 + a[1];
}

fn Difference(t: (i32, i32)) -> i32 { return t.0 - t.1; }

fn Generic[T: Core.Copy](x: T) -> (i32, T) {
  return (({.x = 5, .y = 6} as Point).x, x);
}

fn Run() -> i32 {
  Core.Print(at_file_scope.0 * 10 + at_file_scope.1);
  Core.Print(Tuple());
  Core.Print(Nested());
  Core.Print(Struct());
  Core.Print(Array());
  Core.Print(Difference((({.x = 9, .y = 2} as Point).x,
                         ({.x = 4, .y = 2} as Point).x)));
  let g: (i32, i32) = Generic(8 as i32);
  Core.Print(g.0 * 10 + g.1);
  return 0;
}
