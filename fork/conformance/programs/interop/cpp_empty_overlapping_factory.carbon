// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
//
// Each C++ factory call must run the overlapping member's initializer
// once. Copying the first object into an array must not run it again.
// Check both tag addresses and the spacing of the enclosing objects.

import Core library "io";
import Cpp inline '''c++
struct Tag {};

inline int made = 0;
inline Tag MakeTag() {
  ++made;
  return {};
}

struct alignas(16) Holder {
  [[no_unique_address]] Tag tag = MakeTag();
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
static_assert(sizeof(Holder) == 16 && alignof(Holder) == 16);
static_assert(__builtin_offsetof(Holder, tag) == 0);
static_assert(__is_trivially_copyable(Holder));

inline Holder MakeHolder() { return {}; }
inline int Count() { return made; }

using Addr = __UINTPTR_TYPE__;
inline int Check(int after_first, const void* _Nonnull a,
                 const void* _Nonnull a_tag, const void* _Nonnull b,
                 const void* _Nonnull b_tag) {
  if (after_first != 1 || made != 2) {
    return 1;
  }
  volatile Addr start = reinterpret_cast<Addr>(a);
  volatile Addr next = reinterpret_cast<Addr>(b);
  if (start % alignof(Holder) != 0 || next - start != sizeof(Holder)) {
    return 2;
  }
  return a == a_tag && b == b_tag ? 0 : 3;
}
''';

fn Run() -> i32 {
  var first: Cpp.Holder = Cpp.MakeHolder();
  let after_first: i32 = Cpp.Count();
  Core.Print(after_first);
  var pair: array(Cpp.Holder, 2) = (first, Cpp.MakeHolder());
  Core.Print(Cpp.Count());
  return Cpp.Check(after_first, &pair[0], &pair[0].tag, &pair[1], &pair[1].tag);
}
