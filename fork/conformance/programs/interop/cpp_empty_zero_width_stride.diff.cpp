// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct alignas(16) Marker {
  unsigned : 0;
  unsigned : 0;
};

struct Pair {
  Marker marks[2];
};

auto Markers() -> Pair {
  Marker blank = {};
  return {{blank, {}}};
}

auto main() -> int {
  auto pair = Markers();
  std::printf("%zu\n", sizeof(pair.marks[0]));
}
