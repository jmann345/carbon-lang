// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
struct Square {
  virtual int Sides() const { return 4; }
  virtual ~Square() {}
};
''';

class Tile {
  extend base: Cpp.Square;
  var color: i32;
}

fn SidesOfTile() -> i32 {
  var tile: Tile = {.base = Cpp.Square.Square(), .color = 1};
  return tile.Sides();
}

fn Twice[T: Core.Copy](t: T) -> (T, T) { return (t, t); }
