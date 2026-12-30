// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

inline unsigned trace = 0;
struct Token {
  ~Token() { trace = 10 * trace + 2; }
};
struct Owner {
  [[no_unique_address]] Token token;
  ~Owner() { trace = 10 * trace + 1; }
};
struct Nested {
  [[no_unique_address]] Owner owner;
};
static_assert(__is_empty(Owner) && __is_aggregate(Owner));
static_assert(__is_empty(Nested) && __is_aggregate(Nested));
static_assert(!__is_trivially_destructible(Nested));
inline int Trace() { return static_cast<int>(trace); }

auto main() -> int {
  {
    Owner object = {};
    std::printf("%d\n", Trace());
  }
  std::printf("%d\n", Trace());
  {
    Nested object = {};
    std::printf("%d\n", Trace());
  }
  std::printf("%d\n", Trace());
}
