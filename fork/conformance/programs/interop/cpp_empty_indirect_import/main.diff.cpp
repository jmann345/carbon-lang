// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct alignas(32) Token {};
using TokenType = Token;
using Item = TokenType;
using Addr = __UINTPTR_TYPE__;
inline int Gap(const Token* a, const Token* b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}

auto main() -> int {
  Item items[] = {{}, {}};
  std::printf("%d\n", Gap(&items[0], &items[1]));
}
