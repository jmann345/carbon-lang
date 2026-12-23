// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   15
//   9
//   18
//
// The C++ code of two libraries calls the same function of an impl (F-044): the
// one of the library that declares the class, and the one of a library that
// imports it, which also derives a C++ class from the Carbon class. Carbon then
// calls the member on an object of that C++ class.

import Core library "io";
import Cpp;
import library "shapes";

inline Cpp '''
struct Tile : Carbon::Square {
  int Twice() const { return Area() * 2; }
};
Tile MakeTile(int side) { Tile t; t.side = side; return t; }
int AreaInMain(const Carbon::Box& b) { return b.Area(); }
''';

fn Run() -> i32 {
  var b: Box = {.base = {.side = 3}, .height = 5};
  Core.Print(CallInLibrary(b));
  Core.Print(Cpp.AreaInMain(b));
  var t: Cpp.Tile = Cpp.MakeTile(3);
  Core.Print(t.Area());
  Core.Print(t.Twice());
  return 0;
}
