// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "box";

import Cpp inline '''c++
struct Item { int value; };
inline Item* _Nonnull NewItem() { static Item item{4}; return &item; }
''';

class Box(T: type) {
  var item: Cpp.Item*;
  var t: T;
}

fn Wrap[T: Core.Copy](t: T) -> Box(T) {
  return {.item = Cpp.NewItem(), .t = t};
}
