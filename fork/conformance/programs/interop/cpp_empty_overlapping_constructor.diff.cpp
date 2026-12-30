// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

inline int made = 0;
struct Loud {
  Loud() { ++made; }
};

struct Holder {
  [[no_unique_address]] Loud loud;
};

struct Wrapper {
  [[no_unique_address]] Holder holder;
};

auto main() -> int {
  Holder h = {};
  std::printf("%d\n", made);
  Wrapper w = {};
  std::printf("%d\n", made);
  [[maybe_unused]] Holder copy_h = h;
  [[maybe_unused]] Wrapper copy_w = w;
  std::printf("%d\n", made);
}
