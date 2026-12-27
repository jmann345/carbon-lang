// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Shifter {
  int calls = 0;

  template <typename... Prefix, typename... Pointers>
  int Shift(Prefix&&..., int& first, Pointers&&... pointers) {
    first += ++calls;
    int* saved[] = {&first, pointers...};
    int i = 0;
    ((pointers = saved[i++]), ...);
    return *saved[i];
  }
};

int main() {
  Shifter s;
  int a = 10;
  int b = 20;
  int c = 30;
  int d = 40;
  int* p = &b;
  int* q = &c;
  int* r = &d;

  std::printf("%d\n", s.Shift(a, p, q, r));
  std::printf("%d\n", s.calls);
  std::printf("%d\n", a);
  a = 99;
  std::printf("%d\n", *p);
  std::printf("%d\n", *q);
  std::printf("%d\n", *r);
}
