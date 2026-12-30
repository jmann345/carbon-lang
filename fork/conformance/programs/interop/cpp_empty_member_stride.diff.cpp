// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdint>
#include <cstdio>

struct Tiny {};
struct alignas(16) Holder {
  [[no_unique_address]] Tiny t;
};

auto main() -> int {
  Holder rows[2] = {{}, {}};
  auto address = reinterpret_cast<std::uintptr_t>(&rows[0]);
  std::printf("%d\n", static_cast<int>(sizeof(rows[0])));
  std::printf("%d\n", static_cast<int>(address % alignof(Holder)));
}
