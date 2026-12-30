// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// The factory initializes the base in C++. Each array element has its
// own Root subobject. Pass pointers to the derived elements where the
// native reader expects pointers to those bases.

import Core library "io";
import Cpp inline '''c++
struct alignas(16) Root {};
struct Child : Root {};
static_assert(__is_empty(Child) && sizeof(Child) == 16);
inline Child Make() { return {}; }
using Addr = __UINTPTR_TYPE__;
inline int Gap(const Root* _Nonnull a, const Root* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';

fn Run() {
  var items: array(Cpp.Child, 2) = (Cpp.Make(), Cpp.Make());
  Core.Print(Cpp.Gap(&items[0], &items[1]));
}
