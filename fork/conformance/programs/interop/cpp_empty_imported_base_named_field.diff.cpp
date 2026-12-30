// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Root {
  Root() {}
};
struct Plain {
  Root base;
  int n;
};
struct Derived : Root {
  int n;
};

using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* a, const void* b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}

auto main() -> int {
  Plain plain[] = {{Root(), 37}, {Root(), 41}};
  Derived derived[] = {{Root(), 43}, {Root(), 47}};

  std::printf("%d\n", Gap(&plain[0].base, &plain[0].n));
  std::printf("%d\n", Gap(&plain[0], &plain[1]));
  std::printf("%d\n", Gap(static_cast<Root*>(&derived[0]), &derived[0].n));
  std::printf("%d\n", Gap(&derived[0], &derived[1]));
}
