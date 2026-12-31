// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdint>
#include <cstdio>

struct Empty {};
struct alignas(16) Block {};

auto main() -> int {
  Empty small[2] = {{}, {}};
  Block large[2] = {{}, {}};
  std::printf("%zu\n%zu\n%zu\n", sizeof(small[0]), sizeof(large[0]),
              static_cast<std::size_t>(reinterpret_cast<std::uintptr_t>(large) %
                                       alignof(Block)));
}
