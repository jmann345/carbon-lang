// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Token {
  int id;
  explicit Token(int n) : id(n) { std::printf("%d\n", id); }
  Token(const Token&) = delete;
  ~Token() { std::printf("%d\n", -id); }
};

struct Source {
  int id;
  operator Token() const { return Token(id); }
};

struct Pair {
  Token item;
  int k;
};

static void Use(const Pair& x) { std::printf("%d\n", x.k); }

int main() {
  Use({Token(1), 5});
  Use({Source{2}, 6});
  return 0;
}
