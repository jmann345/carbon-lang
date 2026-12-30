// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH Carbon passes a return slot to a C++ virtual entry that returns the class in registers
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//
// Isolate CallNew from cpp_vtable_new_function_returns_class. Its only
// explicit input is an integer. The other program also passes a record.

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
}

fn CallNew(square: Square*) -> i32 { return square->New(5).id; }

fn Run() -> i32 {
  var square: Square = {.base = Cpp.Shape.Shape()};
  Core.Print(CallNew(&square));
  return 0;
}
