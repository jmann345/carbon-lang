// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   0
//   0
//
// Imported fields of the same name and type retain their role when a
// generic base is substituted. Both specializations have a genuine base.

import Core library "io";
import library "tags";
import Cpp inline '''c++
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';

fn Run() {
  var plain: Plain = {.base = {}, .n = 37};
  var same: Derived(3) = {.base = {}, .n = 41};
  var other: Derived(5) = {.base = {}, .n = 43};

  Core.Print(Cpp.Gap(&plain.base, &plain.n));
  Core.Print(Cpp.Gap(&same.base, &same.n));
  Core.Print(Cpp.Gap(&other.base, &other.n));
}
