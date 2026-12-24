// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   2
//   1
//
// C++ code of this file uses the namespace `std` after this file got classes of
// it from the library. Clang has to find its own `std::initializer_list` there.

import Core library "io";
import Cpp;
import library "error";

fn Before() -> bool {
  return Error() == Error() and Thread() == Thread();
}

inline Cpp '''
#include <initializer_list>
struct Pair {
  Pair(std::initializer_list<int> list) : value(100 + list.size()) {}
  Pair(int first, int) : value(first) {}
  int value;
};
inline int FromBraces() { Pair p{3, 4}; return p.value; }

#include <vector>
#include <typeinfo>
inline int Size() { return std::vector<int>{5, 6}.size(); }
inline bool SameType(const std::exception& e) {
  return typeid(e) == typeid(std::exception);
}
''';

fn Run() -> i32 {
  if (Before()) {
    Core.Print(Cpp.FromBraces());
    Core.Print(Cpp.Size());
  }
  if (Cpp.SameType(*Error())) {
    Core.Print(1);
  }
  return 0;
}
