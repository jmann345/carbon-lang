// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//
// Classes with the same name in two classes are two types, and functions with
// the same name in two classes are two functions. A template that gets one of
// them as an argument is another specific than with the other.

import Core library "io";

class Square {
  class Side {
    fn Get(unused self) -> i32 { return 1; }
  }
  fn Count() -> i32 { return 3; }
}

class Circle {
  class Side {
    fn Get(unused self) -> i32 { return 2; }
  }
  fn Count() -> i32 { return 4; }
}

fn GetSide[template T: type](side: T) -> i32 { return side.Get(); }
fn Call[template F: type](function: F) -> i32 { return function(); }

fn Run() -> i32 {
  let square_side: Square.Side = {};
  let circle_side: Circle.Side = {};
  Core.Print(GetSide(square_side));
  Core.Print(GetSide(circle_side));
  Core.Print(Call(Square.Count));
  Core.Print(Call(Circle.Count));
  return 0;
}
