// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping

// EXPECT-EXIT: 0
//
// The struct member and the inherited base have the same spelling and type.
// Only the latter may share the address of the next member.

import Core library "io";
import Cpp inline '''c++
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';

base class Tag {}
alias Plain = {.base: Tag, .n: i32};
class Derived { extend base: Tag; var n: i32; }

fn Run() {
  var plain: array(Plain, 2) = (
      {.base = {}, .n = 37}, {.base = {}, .n = 41});
  var derived: array(Derived, 2) = (
      {.base = {}, .n = 43}, {.base = {}, .n = 47});

  Core.Print(Cpp.Gap(&plain[0].base, &plain[0].n));
  Core.Print(Cpp.Gap(&plain[0], &plain[1]));
  Core.Print(Cpp.Gap(&derived[0].base, &derived[0].n));
  Core.Print(Cpp.Gap(&derived[0], &derived[1]));
}
