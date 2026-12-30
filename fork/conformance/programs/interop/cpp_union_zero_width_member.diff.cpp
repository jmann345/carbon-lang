// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

union Active {
  int n;
  unsigned : 0;
};

auto Read(Active x) -> int { return x.n; }

auto main() -> int {
  Active active = {42};
  std::printf("%d\n", Read(active));
}
