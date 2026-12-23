// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH Carbon calls a virtual function that a Carbon class adds to a C++ vtable with the calling convention of Carbon, but its slot has a C++ function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//
// A Carbon class with a C++ base declares virtual functions that the base does
// not have. One returns a small class and one takes one, and C++ passes such a
// class in registers. The call runs the implementation for the object
// (docs/design/classes.md, "Virtual methods").

import Core library "io";
import Cpp inline '''c++
struct Shape { virtual ~Shape() {} };
''';

class Result { var id: i32; var padding: i64; }

base class Square {
  extend base: Cpp.Shape;
  virtual fn New(unused self, n: i32) -> Result {
    return {.id = n + 1, .padding = 0};
  }
  virtual fn Id(unused self, result: Result) -> i32 { return result.id; }
}

fn CallNew(square: Square*) -> i32 { return square->New(5).id; }
fn CallId(square: Square*) -> i32 {
  return square->Id({.id = 7, .padding = 0});
}

fn Run() -> i32 {
  var square: Square = {.base = Cpp.Shape.Shape()};
  Core.Print(CallNew(&square));
  Core.Print(CallId(&square));
  return 0;
}
