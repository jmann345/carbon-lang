// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct alignas(16) Root {};
struct Bare : Root {};
struct Filled : Root {
  int n;
};
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* a, const void* b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}

auto main() -> int {
  Bare a[2]{};
  Filled b[] = {{{}, 37}, {{}, 53}};
  std::printf("%zu\n%d\n", alignof(Bare), Gap(&a[0], &a[1]));
  std::printf("%zu\n%zu\n", alignof(Filled), sizeof(Filled));
  std::printf("%d\n%d\n", Gap(&b[0], &b[0].n), Gap(&b[0], &b[1]));
}
