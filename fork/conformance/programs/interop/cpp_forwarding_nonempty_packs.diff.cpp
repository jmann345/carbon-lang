// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

template <typename... Prefix, typename Middle, typename... Tail>
int Rebind(Prefix..., Middle&& middle, int& a, int& b, Tail&&... tail) {
  middle = &a;
  ((tail = &b), ...);
  return 10 * sizeof...(Prefix) + sizeof...(Tail);
}

int main() {
  int old = 1, a = 10, b = 20;
  int *p = &old, *q = &old, *r = &old;

  std::printf("%d\n", Rebind<int, int>(old, old, p, a, b, q));
  a = 11;
  b = 23;
  std::printf("%d\n%d\n", *p, *q);

  std::printf("%d\n", Rebind<int>(old, q, a, b, p, r));
  a = 17;
  b = 37;
  std::printf("%d\n%d\n%d\n", *q, *p, *r);
}
