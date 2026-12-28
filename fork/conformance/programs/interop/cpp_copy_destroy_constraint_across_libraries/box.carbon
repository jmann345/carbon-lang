// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "box";

import Cpp inline '''c++
struct Item {
  Item() {}
  Item(const Item& other) : value(other.value) {}
  ~Item() {}
  int value = 0;
};
''';

class Box(T: Core.Copy & Core.Destroy) {}

interface Kind { fn Get() -> i32; }
impl forall [T: Core.Copy & Core.Destroy] Box(T) as Kind { fn Get() -> i32 { return 1; } }
impl Box(Cpp.Item) as Kind { fn Get() -> i32 { return 2; } }

fn KindInLibrary() -> i32 { return Box(Cpp.Item).(Kind.Get)(); }
