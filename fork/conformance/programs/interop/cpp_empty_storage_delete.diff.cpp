// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

static int drops;
struct E {
  ~E() { ++drops; }
};

static void Heap(int n) {
  auto* a = new E[n];
  delete[] a;
}

int main() {
  Heap(0);
  std::printf("%d\n", drops);
  Heap(4);
  std::printf("%d\n", drops);
}
