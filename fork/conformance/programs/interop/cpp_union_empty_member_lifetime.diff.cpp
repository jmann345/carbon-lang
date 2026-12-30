// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

inline unsigned trace = 0;
inline int Record(int digit) {
  trace = 10 * trace + static_cast<unsigned>(digit);
  return digit;
}
inline int Trace() { return static_cast<int>(trace); }

struct Token {
  ~Token() { Record(3); }
};
struct alignas(16) Holder {
  [[no_unique_address]] Token token;
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));

union Number {
  int n;
  Holder inactive;
  ~Number() { Record(n); }
};
union Live {
  Holder item;
  int inactive;
  ~Live() {
    Record(2);
    item.~Holder();
  }
};
static_assert(__is_aggregate(Number) && __is_aggregate(Live));

struct Row {
  Number left;
  Live owned;
  Number right;
};
struct Frame {
  int prefix;
  Row row;
  int suffix;
};

auto main() -> int {
  {
    Frame p = {Record(4), {{6}, {{}}, {Record(5)}}, 7};
    std::printf("%d\n", Trace());
    std::printf("%d\n", p.prefix);
    std::printf("%d\n", p.row.left.n);
    std::printf("%d\n", p.row.right.n);
    std::printf("%d\n", p.suffix);
  }
  std::printf("%d\n", Trace());
}
