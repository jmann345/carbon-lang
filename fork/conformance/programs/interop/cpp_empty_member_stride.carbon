// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// A member may overlap other parts of Holder. Two complete Holders in
// an array still occupy separate slots with the native size and alignment.

import Core library "io";
import Cpp inline '''c++
struct Tiny {};
struct alignas(16) Holder {
  [[no_unique_address]] Tiny t;
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
inline int Offset(const void* _Nonnull p) {
  return static_cast<int>(reinterpret_cast<Addr>(p) % alignof(Holder));
}
''';

fn Run() {
  var rows: array(Cpp.Holder, 2) = ({}, {});
  Core.Print(Cpp.Gap(&rows[0], &rows[1]));
  Core.Print(Cpp.Offset(&rows[0]));
}
