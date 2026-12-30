// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

inline int made = 0;
struct alignas(8) Built {
  Built() { ++made; }
};

auto Make() -> Built { return Built(); }

auto main() -> int {
  Built built[2] = {Make(), Make()};
  std::printf("%d\n%zu\n", made, sizeof(built[0]));
}
