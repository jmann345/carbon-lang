// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

import Core library "io";

fn SquareArea(s: Square) -> i32 { return s.side * s.side; }

fn PairArea(first: i32, second: i32) -> i32 {
  return AreaOf({.first = {.side = first}, .second = {.side = second}} as Pair);
}

// Only this file can see the class, so its `impl` is here.
class Frame { var outer: Square; var inner: Square; }

impl Frame as HasArea {
  fn Area(self) -> i32 { return AreaOf(self.outer) - AreaOf(self.inner); }
}

fn FrameArea(outer: i32, inner: i32) -> i32 {
  return AreaOf({.outer = {.side = outer}, .inner = {.side = inner}} as Frame);
}

// Only this file can see the interface with this argument.
impl Square as ConvertsTo(Frame) {
  fn Convert(self) -> Frame {
    return {.outer = {.side = self.side + 1}, .inner = {.side = self.side}};
  }
}

fn FrameOf[T: ConvertsTo(Frame)](shape: T) -> Frame {
  return shape.Convert();
}

fn FrameAreaOfSquare(s: Square) -> i32 { return AreaOf(FrameOf(s)); }

class Canvas {
  var side: i32;
  impl as HasArea {
    fn Area(self) -> i32 { return self.side * self.side; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.side); }
  }
}

var canvas: Canvas = {.side = 4};

fn GetCanvas() -> Canvas* { return &canvas; }

fn CanvasArea(canvas: Canvas*) -> i32 { return AreaOf(*canvas); }

// Prints the area, and then the side when the object is destroyed.
fn PrintLargerCanvas(canvas: Canvas*) {
  var larger: Canvas = {.side = canvas->side + 1};
  Core.Print(AreaOf(larger));
}
