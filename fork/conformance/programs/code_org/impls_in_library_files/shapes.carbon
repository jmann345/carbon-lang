// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

interface HasArea {
  fn Area(self) -> i32;
}

interface ConvertsTo(T: type) {
  fn Convert(self) -> T;
}

class Square { var side: i32; }

// Defined in the impl file.
private fn SquareArea(s: Square) -> i32;

// Other files can use this `impl`, so it is in the API file.
impl Square as HasArea {
  fn Area(self) -> i32 { return SquareArea(self); }
}

private class Pair { var first: Square; var second: Square; }

// The impl file can use this `impl`, so it is in the API file too.
impl Pair as HasArea {
  fn Area(self) -> i32 {
    return SquareArea(self.first) + SquareArea(self.second);
  }
}

fn AreaOf[T: HasArea](shape: T) -> i32 {
  return shape.Area();
}

fn PairArea(first: i32, second: i32) -> i32;
fn FrameArea(outer: i32, inner: i32) -> i32;
fn FrameAreaOfSquare(s: Square) -> i32;

// Other files only have pointers to a `Canvas`. Its definition and its
// `impl`s are in the impl file.
class Canvas;
fn GetCanvas() -> Canvas*;
fn CanvasArea(canvas: Canvas*) -> i32;
fn PrintLargerCanvas(canvas: Canvas*);
