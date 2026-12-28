// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Cpp;

private class Item {
  var kind: i32;
  var id: i32;
  fn Get(self) -> i32 { return self.id + 20; }
}

fn MakeB(id: i32) -> Item { return {.kind = 100, .id = id}; }

inline Cpp '''c++
template <typename T> inline int ReadId(const T& item) { return item.id; }

inline int ReadB(int id) { return ReadId(Carbon::MakeB(id)); }
''';

fn IdInB(id: i32) -> i32 { return Cpp.ReadB(id); }
