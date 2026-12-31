// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "rows";

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }

fn Three[T: Core.Copy & Core.Destroy](row: (Slot(T), i32, bool)) -> i32 {
  match (row) {
    case (_: Slot(T), 0, true) => { return 1; }
    case (_: Slot(T), 1, _: bool) => { return 2; }
    case (_: Slot(T), n: i32, false) => { return n * 10; }
    default => { return 3; }
  }
}

fn Nested[T: Core.Copy & Core.Destroy](row: ((Slot(T), i32), i64)) -> i32 {
  match (row) {
    case ((_: Slot(T), 7), 8) => { return 78; }
    case ((_: Slot(T), 7), _: i64) => { return 70; }
    default => { return 0; }
  }
}

class Holder(T: Core.Copy & Core.Destroy) {
  fn Count(slot: Slot(T), n: i32) -> i32 {
    match ((slot, n)) {
      case (_: Slot(T), 7) => { return 70; }
      default => { return n; }
    }
  }
}
