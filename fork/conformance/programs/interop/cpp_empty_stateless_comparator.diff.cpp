// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Less {
  bool operator()(int a, int b) const { return a < b; }
};

struct Sorter {
  [[no_unique_address]] Less less;
  int Min(int a, int b) const { return less(a, b) ? a : b; }
};

struct alignas(16) Table {
  [[no_unique_address]] Sorter sorter;
};

struct Row {
  Sorter s;
  int n;
};

auto main() -> int {
  const Sorter s = {};
  Row r = {{}, 6};
  Table tables[2] = {{}, {}};
  std::printf("%d\n", s.Min(8, 3));
  std::printf("%d\n", r.s.Min(4, 5) + r.n);
  std::printf("%d\n", tables[1].sorter.Min(9, 7));
  std::printf("%zu\n", sizeof(tables[0]));
}
