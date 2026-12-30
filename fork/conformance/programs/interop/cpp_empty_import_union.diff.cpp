// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdint>
#include <cstdio>

union alignas(8) Empty {};

auto main() -> int {
  Empty elements[2] = {{}, {}};
  std::printf("%zu\n", sizeof(elements[0]));
  const void* volatile observed = &elements[0];
  auto address = reinterpret_cast<std::uintptr_t>(observed);
  std::printf("%d\n", static_cast<int>(address % alignof(Empty)));
}
