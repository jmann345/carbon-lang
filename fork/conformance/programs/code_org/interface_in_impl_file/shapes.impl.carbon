// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

interface HasPerimeter {
  fn Get(self) -> i32;
  default fn Doubled(self) -> i32 { return 2 * self.Get(); }
  final fn Tripled(self) -> i32 { return 3 * self.Get(); }
}

impl Square as HasPerimeter {
  fn Get(self) -> i32 { return 4 * self.side; }
}

fn PerimeterOf[T: HasPerimeter](shape: T) -> i32 {
  return shape.Get();
}

fn Perimeter(s: Square) -> i32 { return PerimeterOf(s); }

fn DoubledPerimeter(s: Square) -> i32 {
  return s.(HasPerimeter.Doubled)() + s.(HasPerimeter.Tripled)();
}

// Declared first, and with a parameter.
interface ScalesBy(T: type);
interface ScalesBy(T: type) {
  fn Scale(self, factor: T) -> i32;
}

impl Square as ScalesBy(i32) {
  fn Scale(self, factor: i32) -> i32 { return self.side * factor; }
}

fn ScaleBy[T: type, U: ScalesBy(T)](shape: U, factor: T) -> i32 {
  return shape.Scale(factor);
}

fn Scaled(s: Square, factor: i32) -> i32 { return ScaleBy(s, factor); }

class Outer {
  interface HasSide {
    fn Side(self) -> i32;
  }
}

impl Square as Outer.HasSide {
  fn Side(self) -> i32 { return self.side; }
}

fn InClass(s: Square) -> i32 { return s.(Outer.HasSide.Side)(); }

fn InFunction(s: Square) -> i32 {
  interface HasNextSide {
    fn NextSide(self) -> i32;
  }
  impl Square as HasNextSide {
    fn NextSide(self) -> i32 { return self.side + 1; }
  }
  return s.(HasNextSide.NextSide)();
}

// A class satisfies this with a function of its own.
template constraint HasCorners {
  fn Corners(self) -> i32;
}

class Triangle {
  var side: i32;
  fn Corners(unused self) -> i32 { return 3; }
}

fn CornersOf[template T: HasCorners](shape: T) -> i32 {
  return shape.Corners();
}

fn Structural(s: Square) -> i32 {
  return CornersOf({.side = s.side} as Triangle);
}
