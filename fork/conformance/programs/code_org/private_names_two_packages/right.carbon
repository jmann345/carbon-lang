// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Right library "item";

private var next: i32 = 2;
alias next_id = next;

private class Item {
  fn Get(self) -> i32 { return self.id; }
  var id: i32;
}

fn Make() -> Item { return {.id = next}; }
