// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct alignas(16) Root {};
struct Child : Root {};
static_assert(__is_empty(Child) && sizeof(Child) == 16);
inline Child Make() { return {}; }
using Addr = __UINTPTR_TYPE__;
inline int Gap(const Root* a, const Root* b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}

auto main() -> int {
  Child items[] = {Make(), Make()};
  std::printf("%d\n", Gap(&items[0], &items[1]));
}
