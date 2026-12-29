// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   1
//   2
//
// The named copy from Get has its own cleanup. DefaultOptionalStorage
// explicitly destroys its engaged field later. The empty optional owns none.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { Mark = 7 };
''';

var drops: i32 = 0;

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(unused ref self) { ++drops; }
}

fn Hold(value: Cpp.Tag) {
  var unused empty: Core.Optional(Cpp.Tag) = Core.Optional(Cpp.Tag).None();
  var slot: Core.Optional(Cpp.Tag) = Core.Optional(Cpp.Tag).Some(value);
  if (slot.HasValue()) {
    var copy: Cpp.Tag = slot.Get();
    Core.Print(copy as i32);
  }
  Core.Print(drops);
}

fn Run() {
  Hold(Cpp.Tag.Mark);
  Core.Print(drops);
}
