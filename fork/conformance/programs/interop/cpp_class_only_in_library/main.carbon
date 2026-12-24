// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   12
//   4
//   12
//   12
//   8
//   9
//   1
//   12
//   0
//   2
//
// This file has no C++ declaration of the classes that the library uses. It
// passes pointers to them along, in Carbon code. The result is the same as with
// `--share-cpp-ast`, where the file has the classes.

import Core library "io";
import Cpp;
import library "shapes";

fn AsConst[T: type](p: T*) -> const T* { return p; }

fn Run() -> i32 {
  Core.Print(SumOf(Point()));
  SetX(Point(), 8);
  Core.Print(SumOf(Point()));

  // A class with a field, and a generic class with the class as its argument.
  let square: Shape = Square();
  Core.Print(square.sides);
  Core.Print(SumOf(square.corner));
  Core.Print(SumOf(PointRef().Get()));

  // The conversion itself is an error so far.
  Core.Print(XOf(AsConst(Point())));

  // A class that derives from it.
  Core.Print(IdOf(Named()));

  if (square.corner == Point()) {
    Core.Print(1);
  }
  if (FindPoint(1).HasValue()) {
    Core.Print(SumOf(FindPoint(1).Get()));
  }
  if (not FindPoint(0).HasValue()) {
    Core.Print(0);
  }

  // The `impl` of the library, and not the one for all types.
  Core.Print(KindOf(Point()));
  return 0;
}
