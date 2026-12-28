// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

base class Square {
  extend base: Shape;
  var side: i32;
  override fn Get(self) -> i32 { return self.n + self.side * 100; }
}

base class Box(T: type) {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n + 5; }
}

base class Adapter { adapt Shape; }
class OnAdapter { extend base: Adapter; }

fn GetShape(generic N: i32) -> i32 {
  let shape: Shape = {.n = N};
  return shape.Get();
}

fn GetSquare(generic N: i32) -> i32 {
  var square: Square = {.base = {.n = N}, .side = 2};
  return square.Get();
}

fn GetBox(generic N: i32) -> i32 {
  let box: Box(i32) = {.n = N};
  return box.Get();
}

fn GetFieldOfAdapter(generic N: i32) -> i32 {
  let on: OnAdapter = {.base = ({.n = N} as Shape) as Adapter};
  return (on.base as Shape).n;
}
