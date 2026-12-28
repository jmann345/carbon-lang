// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp;

private class Item {
  var id: i32;
  fn Get(self) -> i32 { return self.id + 10; }
}

fn MakeA(id: i32) -> Item { return {.id = id}; }

inline Cpp '''c++
template <typename T> inline int ReadId(const T& item) { return item.id; }

inline int ReadA(int id) { return ReadId(Carbon::MakeA(id)); }
''';

fn IdInA(id: i32) -> i32 { return Cpp.ReadA(id); }
