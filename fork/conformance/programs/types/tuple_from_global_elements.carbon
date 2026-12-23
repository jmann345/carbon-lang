// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   435
//   675
//   89
//   98
//
// A tuple, struct or array is made from the elements of objects at file scope,
// in Carbon and in C++. An element of a durable reference is a durable
// reference, wherever the variable is (docs/design/values.md, "Durable
// reference expressions"), so its value is read when the literal is converted.

import Core library "io";
import Cpp inline '''c++
struct Size { int width; int height; };
inline Size size = {8, 9};
''';

class Point {
  var x: i32;
  var y: i32;
}

fn Seed(n: i32) -> i32 { return n; }

var pair: (i32, i32) = (Seed(1), Seed(2));
var list: array(i32, 3) = (Seed(3), Seed(4), Seed(5));
var point: Point = {.x = Seed(6), .y = Seed(7)};

fn Digits(t: (i32, (i32, i32))) -> i32 {
  return t.0 * 100 + t.1.0 * 10 + t.1.1;
}

fn Swapped() -> (i32, i32) {
  return (Cpp.size.height, Cpp.size.width);
}

fn Run() -> i32 {
  var swapped: (i32, i32) = (pair.1, pair.0);
  Core.Print(swapped.0 * 10 + swapped.1);

  Core.Print(Digits((list[1], (list[0], list[2]))));

  let mixed: {.p: Point, .last: i32} =
      {.p = {.x = point.x, .y = point.y}, .last = list[2]};
  Core.Print(mixed.p.x * 100 + mixed.p.y * 10 + mixed.last);

  // The current values are used, not those at the start.
  Cpp.size.width = 9;
  Cpp.size.height = 8;
  let sizes: array(i32, 2) = (Cpp.size.height, Cpp.size.width);
  Core.Print(sizes[0] * 10 + sizes[1]);
  Core.Print(Swapped().1 * 10 + Swapped().0);
  return 0;
}
