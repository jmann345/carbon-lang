// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   13
//   21
//   7
//   16
//   25
//   -5
//
// An `impl` is in the API file of its library, except if only the impl file can
// see one of the names in it ("Access" and "Orphan rule" in
// docs/design/generics/details.md). The functions of an `impl` in the API file
// can call functions that the impl file defines. The `impl`s of a class that is
// defined in the impl file are there too.

import Core library "io";
import library "shapes";

fn Run() {
  Core.Print(AreaOf({.side = 3} as Square));
  Core.Print(PairArea(2, 3));
  Core.Print(FrameArea(5, 2));
  Core.Print(FrameAreaOfSquare({.side = 3}));

  let canvas: Canvas* = GetCanvas();
  Core.Print(CanvasArea(canvas));
  PrintLargerCanvas(canvas);
}
