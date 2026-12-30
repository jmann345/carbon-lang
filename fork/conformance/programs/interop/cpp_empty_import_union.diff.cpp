// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

union alignas(8) Empty {};

auto main() -> int {
  Empty elements[2] = {{}, {}};
  std::printf("%zu\n", sizeof(elements[0]));
}
