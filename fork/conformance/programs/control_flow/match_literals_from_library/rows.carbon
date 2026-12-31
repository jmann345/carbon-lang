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
    case ((_: Slot(T), 3 + 4), _: i64) => { return 70; }
    default => { return 0; }
  }
}

fn CountDown[T: Core.Copy & Core.Destroy](slot: Slot(T), from: i32) -> i32 {
  let (_: Slot(T), -1) = (slot, from) else {
    var n: i32 = from;
    var steps: i32 = 0;
    while (let {.slot = _: Slot(T), .more = true} =
               {.slot = slot, .more = n > 0}) {
      n -= 1;
      steps += 1;
    }
    return steps;
  }
  return -1;
}

class Holder(T: Core.Copy & Core.Destroy) {
  fn Count(slot: Slot(T), n: i32) -> i32 {
    if (let (_: Slot(T), 7) = (slot, n)) { return 70; }
    return n;
  }
}

interface Ranked {
  fn Rank(self, n: i32) -> i32;
}

impl forall [T: Core.Copy & Core.Destroy] Slot(T) as Ranked {
  fn Rank(self, n: i32) -> i32 {
    match ((self, n)) {
      case (_: Slot(T), -6) => { return 6; }
      default => { return 0; }
    }
  }
}
