// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Selector;

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }

fn Select[T: Core.Copy & Core.Destroy](row: (Slot(T), i32)) -> i32 {
  match (row) {
    case (_: Slot(T), 0) => { return 1; }
    default => { return 2; }
  }
}
