// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   50
//   6
//   7
//   80
//   9000
//   100
//   20
//   3
//
// An object of a class of another library needs the vtable of the class, but not
// the types in the signatures of its virtual functions. This file can't import
// the ones here, and doesn't use them.

import Core library "io";
import library "shapes";

class Pair {
  var polygon: Polygon;
  var square: Square;
}

let constant: Polygon = {.base = {}, .sides = 7};

fn CallGeneric[T: Core.Destroy](unused x: T*) -> i32 {
  var square: Square = {.base = {.base = {}, .sides = 8}};
  return CallSides(&square);
}

fn Run() -> i32 {
  var polygon: Polygon = {.base = {}, .sides = 3};
  Core.Print(CallSides(&polygon));

  var pair: Pair = {.polygon = Polygon.Make(4),
                    .square = {.base = Polygon.Make(5)}};
  Core.Print(CallSides(&pair.polygon));
  Core.Print(CallSides(&pair.square));

  Core.Print((Polygon.Make(6) as Polygon).Sides());
  Core.Print(constant.Sides());
  var n: i32 = 0;
  Core.Print(CallGeneric(&n));
  Core.Print(CallLocal(&n));

  var regular: Regular(i32) = {.base = Polygon.Make(1)};
  Core.Print(CallSides(&regular));

  var tile: Tile(bool) = {.base = {.base = Polygon.Make(2)}};
  Core.Print(CallSides(&tile));
  Core.Print(CallLabel(&tile.base));
  return 0;
}
