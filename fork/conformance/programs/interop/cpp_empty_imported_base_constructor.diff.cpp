// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Root {
  Root() {}
};
struct Native : Root {
  int n;
};
inline Native Make(int n) { return {Root(), n}; }
struct Mixed : Root {
  int n;
};
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* a, const void* b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}

auto main() -> int {
  Native a[] = {Make(37), Make(53)};
  std::printf("%d\n%d\n", Gap(&a[0], &a[0].n), Gap(&a[0], &a[1]));
  Mixed b[] = {{Root(), 37}, {Root(), 53}};
  std::printf("%d\n%zu\n", __is_standard_layout(Mixed), sizeof(Mixed));
  std::printf("%d\n%d\n%d\n", Gap(static_cast<Root*>(&b[0]), &b[0].n),
              Gap(&b[0], &b[1]), b[1].n);
}
