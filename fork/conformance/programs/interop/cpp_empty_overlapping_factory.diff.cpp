// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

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

using Addr = __UINTPTR_TYPE__;
inline int Check(int after_first, const void* a, const void* a_tag,
                 const void* b, const void* b_tag) {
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

auto main() -> int {
  Holder first = MakeHolder();
  int after_first = made;
  std::printf("%d\n", after_first);
  Holder pair[] = {first, MakeHolder()};
  std::printf("%d\n", made);
  return Check(after_first, &pair[0], &pair[0].tag, &pair[1], &pair[1].tag);
}
