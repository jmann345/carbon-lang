// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   42
//   17
//
// Empty is the second alternative. Its unused payload bytes leave both
// the tag and the neighboring tuple element meaningful.

import Core library "io";

choice Slot { Full(n: i32), Empty }

class Holder(T: type) {
  static var pair: (Slot, i32) = (Slot.Empty, 17);
}

fn Run() {
  match (Holder(i32).pair.0) {
    case .Empty => { Core.Print(6); }
    default => { Core.Print(-6); }
  }
  Holder(i32).pair.1 = 42;
  Core.Print(Holder(i32).pair.1);
  Core.Print(Holder(i64).pair.1);
}
