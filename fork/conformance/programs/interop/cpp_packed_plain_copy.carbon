// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   57
//   17
//
// Both ordinary Part members have residue 1 modulo 16. The checked
// assignment first initializes a temporary and then stores it in the slot.

import Core library "io";
import Cpp inline '''c++
#include <cstddef>
#include <type_traits>
struct alignas(16) Part { unsigned char data[17]; };
#pragma pack(push, 1)
struct Slots { unsigned char prefix; Part a; Part b; };
#pragma pack(pop)
static_assert(std::is_trivially_copyable_v<Part>);
static_assert(offsetof(Slots, a) == 1 && offsetof(Slots, b) == 33);
alignas(16) static Slots pair;
inline Slots* Reset() {
  pair.prefix = 72;
  for (int i = 0; i < 17; ++i) {
    pair.a.data[i] = i + 1;
    pair.b.data[i] = i + 41;
  }
  return &pair;
}
inline int Check(int start) {
  if (pair.prefix != 72) return -1;
  for (int i = 0; i < 17; ++i) {
    if (pair.a.data[i] != i + start || pair.b.data[i] != i + start) return -2;
  }
  return pair.a.data[16];
}
''';

fn Set[T: Core.Copy](dst: T*, src: T*) { *dst = *src; }

fn Run() -> i32 {
  let p: Cpp.Slots* = Cpp.Reset().Get();
  Set(&p->a, &p->b);
  Core.Print(Cpp.Check(41));
  let q: Cpp.Slots* = Cpp.Reset().Get();
  Set(&q->b, &q->a);
  Core.Print(Cpp.Check(1));
  return 0;
}
