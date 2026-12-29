// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH assignment overwrites the old native object before the right side can return early
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   0
//
// The old element and the first element of the new tuple both exist when
// Fail runs. On early return the unfinished tuple loses its completed part,
// then the local tuple loses its original element (ownership rules 1 and 5).
// Update generics/templates_question_destroys_pending with the repair.
// Its native case currently expects 1 2 -2, omitting the original's -1.

import Core library "io";
import Cpp inline '''c++
inline int live = 0;
struct Item {
  int value = 0;
  Item() { ++live; }
  Item(const Item&) { ++live; }
  ~Item() { --live; }
};
''';

fn Fail() -> Core.Optional(i32) {
  Core.Print(Cpp.live);
  return Core.Optional(i32).None();
}

fn Replace() -> Core.Optional(i32) {
  var pair: (Cpp.Item, i32) = (Cpp.Item.Item(), 0);
  pair = (Cpp.Item.Item(), Fail()?);
  return Core.Optional(i32).Some(1);
}

fn Run() -> i32 {
  Replace();
  Core.Print(Cpp.live);
  return 0;
}
