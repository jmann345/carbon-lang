// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   0
//
// A C++ union with no fields accepts {}. It still has storage and
// alignment. We take element addresses without reading any member.

import Core library "io";
import Cpp inline '''c++
union alignas(8) Empty {};
static_assert(sizeof(Empty) == 8 && alignof(Empty) == 8);
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}

// Read the actual address even when the optimizer knows the declared alignment.
inline int Remainder(const void* _Nonnull p) {
  const void* volatile observed = p;
  return static_cast<int>(reinterpret_cast<Addr>(observed) % alignof(Empty));
}
''';

fn Run() {
  var elements: array(Cpp.Empty, 2) = ({}, {});
  Core.Print(Cpp.Gap(&elements[0], &elements[1]));
  Core.Print(Cpp.Remainder(&elements[0]));
}
