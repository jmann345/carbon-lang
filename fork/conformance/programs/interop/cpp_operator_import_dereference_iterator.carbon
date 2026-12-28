// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 42

import Cpp inline '''c++
#include <map>
using Iter = std::map<int, int>::iterator;
inline std::map<int, int> table = {{1, 40}};
inline Iter Begin() { return table.begin(); }
inline int Check() { return table.begin()->second; }
''';

fn Read[template T: type](it: T) -> i32 { return it->second; }

fn Run() -> i32 {
  let it: Cpp.Iter = Cpp.Begin();
  (*it).second += 1;
  it->second = Read(it) + 1;
  return Cpp.Check();
}
