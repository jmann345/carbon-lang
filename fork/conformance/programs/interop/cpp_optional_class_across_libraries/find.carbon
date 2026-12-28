// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "find";

import Cpp inline '''c++
#ifndef ITEM_H_
#define ITEM_H_
struct Item { int value; };
#endif
inline Item MakeItem(int value) { return Item{value}; }
''';

fn Find(id: i32) -> Core.Optional(Cpp.Item) {
  if (id == 0) {
    return Core.Optional(Cpp.Item).None();
  }
  return Core.Optional(Cpp.Item).Some(Cpp.MakeItem(id * 2));
}
