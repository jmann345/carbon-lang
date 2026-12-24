// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
#include <string>

// The position of a macro's expansion is behind that of all included sources.
#define POLYGON(Name, N)                      \
  struct Name {                               \
    virtual int Sides() const { return N; }   \
    virtual ~Name() {}                        \
  }
POLYGON(Square, 4);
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
