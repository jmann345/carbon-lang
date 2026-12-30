// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "slots";

import library "labels";

union Slot {
  var n: i8;
  var label: Label;
}

fn LabelOf(p: Slot*) -> Label* { return &(*p).label; }
