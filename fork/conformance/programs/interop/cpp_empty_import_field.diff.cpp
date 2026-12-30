// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstddef>
#include <cstdio>

struct alignas(16) Block {};
struct Row {
  unsigned char first;
  Block marker;
  unsigned char last;
};

auto main() -> int {
  std::printf("%zu\n%zu\n%zu\n", offsetof(Row, marker), offsetof(Row, last),
              sizeof(Row));
}
