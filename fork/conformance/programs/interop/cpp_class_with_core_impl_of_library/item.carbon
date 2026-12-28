// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "item";

import Cpp inline '''c++
struct Item {
  Item() {}
  Item(const Item&) = delete;
  int value = 4;
};
''';

impl Cpp.Item as Core.Copy {
  fn Op(unused self: Self) -> Self { return Cpp.Item.Item(); }
}

fn CopyOf[T: Core.Copy](t: T) -> T { return t; }

fn CopyInLibrary() -> i32 { return CopyOf(Cpp.Item.Item()).value; }
