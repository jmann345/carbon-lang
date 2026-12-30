// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

using Addr = __UINTPTR_TYPE__;
inline int assignments = 0;
inline Addr receiver = 0;
struct alignas(64) Pad {
  auto operator=(const Pad&) -> Pad& {
    ++assignments;
    receiver = reinterpret_cast<Addr>(this);
    return *this;
  }
};
static_assert(__is_empty(Pad) && __is_aggregate(Pad));
struct NativeRow {
  int first;
  Pad marker;
  int last;
};
inline int Matches(const void* first, const void* marker, const void* last) {
  auto start = reinterpret_cast<Addr>(first);
  auto slot = reinterpret_cast<Addr>(marker);
  auto end = reinterpret_cast<Addr>(last);
  return start % alignof(NativeRow) == 0 && slot == receiver &&
         slot - start == __builtin_offsetof(NativeRow, marker) &&
         end - start == __builtin_offsetof(NativeRow, last);
}

auto main() -> int {
  NativeRow row = {17, {}, 25};
  Pad source = {};
  row.marker = source;
  std::printf("%d\n", assignments);
  std::printf("%d\n", Matches(&row.first, &row.marker, &row.last));
  std::printf("%d\n", row.first);
  std::printf("%d\n", row.last);
}
