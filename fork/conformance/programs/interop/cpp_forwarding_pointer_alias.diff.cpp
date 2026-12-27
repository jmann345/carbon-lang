// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

template <typename T, typename U>
int Set(T&& p, U&& q, int& target) noexcept {
  p = &target;
  return &p == &q && q == &target;
}

int main() {
  int a = 3;
  int b = 7;
  int* nullable = &a;
  int* pointer = &a;
  std::printf("%d\n", Set(nullable, nullable, b));
  std::printf("%d\n", Set(pointer, pointer, b));
  std::printf("%d\n", *pointer);
  std::printf("%d\n", Set(pointer, nullable, a));
  std::printf("%d\n", *pointer);
  std::printf("%d\n", *nullable);
}
