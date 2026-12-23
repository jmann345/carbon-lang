// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   2
//   3
//   7
//   4
//
// An element of a tuple, struct or class is the result of a C++ function that
// returns a `bool`, a `short` or an enumeration. The C++ thunk writes such a
// result to an address.

import Core library "io";
import Cpp inline '''c++
enum class Color : short { Red = 7 };
inline bool GetBool() { return true; }
inline short GetShort() { return 11; }
inline Color GetColor() { return Color::Red; }
inline int ToInt(Color c) { return static_cast<int>(c); }
''';

class Pair {
  var small: i16;
  var other: i32;
}

class Painted {
  var color: Cpp.Color;
  var other: i32;
}

fn Run() -> i32 {
  var pair: Pair = {.small = Cpp.GetShort(), .other = 2};
  Core.Print(pair.small as i32);
  Core.Print(pair.other);
  var tuple: (bool, i32) = (Cpp.GetBool(), 3);
  if (tuple.0) { Core.Print(tuple.1); }
  var painted: Painted = {.color = Cpp.GetColor(), .other = 4};
  Core.Print(Cpp.ToInt(painted.color));
  Core.Print(painted.other);
  return 0;
}
