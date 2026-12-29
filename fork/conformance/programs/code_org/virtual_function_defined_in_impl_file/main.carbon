// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   9
//   4
//   10
//   4
//   700
//   8
//
// The definitions of virtual functions are outside their classes, in the same
// file and in the implementation file. They repeat `virtual` or `override`, or
// leave it out.

import Core library "io";
import library "shapes";

class Tile {
  extend base: Shapes.Square;
  override fn Area(self) -> i32;
}
override fn Tile.Area(self) -> i32 { return self.base.base.size + 7; }

class SmallBox {
  extend base: Box(i32);
  override fn Area(self) -> i32;
}
fn SmallBox.Area(self) -> i32 { return self.base.size + 1; }

fn Print(shape: Shapes.Shape*) {
  Core.Print(shape->Area());
  Core.Print(shape->Corners());
}
fn PrintBox(box: Box(i32)*) { Core.Print(box->Area()); }

fn Run() {
  var shape: Shapes.Shape = {.size = 2};
  var square: Shapes.Square = {.base = {.size = 3}};
  var tile: Tile = {.base = {.base = {.size = 3}}};
  Print(&shape);
  Print(&square.base);
  Print(&tile.base.base);
  var box: Box(i32) = {.size = 7};
  var small: SmallBox = {.base = {.size = 7}};
  PrintBox(&box);
  PrintBox(&small.base);
}
