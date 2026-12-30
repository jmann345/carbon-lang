// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: DIFF-MISMATCH Carbon places both members at the same offset even though only one contains a second Root
// EXPECT-EXIT: 0
//
// Both is a native class whose second empty base is Root. That subobject
// cannot have the address of the enclosing Root. An unrelated member can
// share the address. The factory initializes both native bases in C++.

import Core library "io";
import Cpp inline '''c++
struct Other {};
struct Root {};
struct Both : Other, Root {};
inline Both Make() { return {}; }
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';

class Repeated { extend base: Cpp.Root; var member: Cpp.Both; }
class Distinct { extend base: Cpp.Root; var member: Cpp.Other; }

inline Cpp '''c++
inline int RootGap(const Root* _Nonnull root, const Both* _Nonnull member) {
  return Gap(root, static_cast<const Root*>(member));
}
inline int RepeatedBytes() { return sizeof(Carbon::Repeated); }
inline int DistinctBytes() { return sizeof(Carbon::Distinct); }
''';

fn Run() {
  var a: Repeated = {.base = {}, .member = Cpp.Make()};
  var b: Distinct = {.base = {}, .member = {}};
  Core.Print(Cpp.RootGap(&a.base, &a.member));
  Core.Print(Cpp.RepeatedBytes());
  Core.Print(Cpp.Gap(&b.base, &b.member));
  Core.Print(Cpp.DistinctBytes());
}
