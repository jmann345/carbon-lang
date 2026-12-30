// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Other {};
struct Root {};
struct Both : Other, Root {};
inline Both Make() { return {}; }
struct Repeated : Root {
  Both member;
};
struct Distinct : Root {
  Other member;
};
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* a, const void* b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}

auto main() -> int {
  Repeated a{{}, Make()};
  Distinct b{};
  std::printf("%d\n%zu\n",
              Gap(static_cast<Root*>(&a), static_cast<Root*>(&a.member)),
              sizeof(a));
  std::printf("%d\n%zu\n", Gap(static_cast<Root*>(&b), &b.member), sizeof(b));
}
