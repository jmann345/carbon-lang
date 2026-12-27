// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

template <typename Head, typename... Gap, typename... Tail>
int Rebind(Head&& first, Gap&&..., int& left, int& right, Tail&&... rest) {
  first = &left;
  ((rest = &right), ...);
  return 10 * sizeof...(Gap) + sizeof...(Tail);
}

template <typename... Gap, typename... Tail>
int Sum(int start, Gap&&..., const Tail&... rest) {
  return (start + ... + *rest);
}

int main() {
  int old = 1, a = 3, b = 7;
  int *p = &old, *q = &old, *r = &old;
  std::printf("%d\n", Rebind(p, a, b, q, r));
  a = 5;
  b = 11;
  std::printf("%d\n%d\n%d\n", *p, *q, *r);
  std::printf("%d\n", Sum(100, p, q, r));
}
