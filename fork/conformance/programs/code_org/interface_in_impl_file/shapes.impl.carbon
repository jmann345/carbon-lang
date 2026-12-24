// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

interface HasPerimeter {
  fn Get(self) -> i32;
}

impl Square as HasPerimeter {
  fn Get(self) -> i32 { return 4 * self.side; }
}

fn PerimeterOf[T: HasPerimeter](shape: T) -> i32 {
  return shape.Get();
}

fn Perimeter(s: Square) -> i32 { return PerimeterOf(s); }
