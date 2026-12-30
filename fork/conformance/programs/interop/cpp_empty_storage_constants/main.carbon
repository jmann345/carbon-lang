// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   23
//   29
//   31
//
// The library builds constants without importing C++. An empty chain can
// share its address with an integer. WithTag instead needs separate bytes
// for its base and its field, plus padding before the integer.

import Core library "io";
import library "objects";
import Cpp;

inline Cpp '''c++
inline int Read(const Carbon::WithTag* p) {
  if (!__is_empty(Carbon::Stamp) || sizeof(Carbon::Stamp) != 1 ||
      sizeof(Carbon::WithStamp) != 4 || sizeof(*p) != 8 ||
      static_cast<const Carbon::Tag*>(p) == &p->tag) return -1;
  return p->n;
}
''';

fn Run() {
  Core.Print(First());
  Core.Print(At(0));
  Core.Print(At(1));
  Core.Print(Cpp.Read(Item()));
}
