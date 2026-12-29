// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   57
//   17
//
// Packed members may have less alignment than a complete Part. Each
// assignment preserves its source and the bytes belonging to the neighbors,
// whether or not the target ABI reuses tail padding.

import Core library "io";
import Cpp inline '''c++
struct alignas(16) Part {
  unsigned char data[17];
  Part() = default;
  Part(const Part&) = default;
  Part(Part&& p) : Part(p) {}
};
#pragma pack(push, 1)
struct Slots {
  unsigned char prefix;
  [[no_unique_address]] Part a;
  [[no_unique_address]] Part b;
  unsigned char fence[sizeof(Part)];
};
#pragma pack(pop)
alignas(16) inline Slots pair;
inline Slots* Reset() {
  pair.prefix = 42;
  for (int i = 0; i < 17; ++i) {
    pair.a.data[i] = i + 1;
    pair.b.data[i] = i + 41;
  }
  for (auto& x : pair.fence) x = 99;
  return &pair;
}
inline int Check(int start) {
  if (pair.prefix != 42) return -1;
  for (int i = 0; i < 17; ++i) {
    if (pair.a.data[i] != i + start || pair.b.data[i] != i + start) return -2;
  }
  for (auto x : pair.fence) if (x != 99) return -3;
  return pair.a.data[16];
}
''';

fn Replace[T: Core.Copy](dst: T*, src: T*) { *dst = *src; }

fn Run() -> i32 {
  let p: Cpp.Slots* = Cpp.Reset().Get();
  Replace(&p->a, &p->b);
  Core.Print(Cpp.Check(41));
  let q: Cpp.Slots* = Cpp.Reset().Get();
  Replace(&q->b, &q->a);
  Core.Print(Cpp.Check(1));
  return 0;
}
