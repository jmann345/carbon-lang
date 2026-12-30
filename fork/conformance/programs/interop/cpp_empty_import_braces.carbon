// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH an imported empty C++ class loses its size and alignment
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   16
//   0
//
// An empty struct literal supplies no fields. Each complete C++ array
// element still occupies sizeof(T) bytes. No adapter or factory intervenes.

import Core library "io";
import Cpp inline '''c++
struct Empty {};
struct alignas(16) Block {};
static_assert(sizeof(Empty) == 1);
static_assert(sizeof(Block) == 16 && alignof(Block) == 16);
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
inline int Remainder(const void* _Nonnull p) {
  return static_cast<int>(reinterpret_cast<Addr>(p) % alignof(Block));
}
''';

fn Run() {
  var small: array(Cpp.Empty, 2) = ({}, {});
  var large: array(Cpp.Block, 2) = ({}, {});
  Core.Print(Cpp.Gap(&small[0], &small[1]));
  Core.Print(Cpp.Gap(&large[0], &large[1]));
  Core.Print(Cpp.Remainder(&large[0]));
}
