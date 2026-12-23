// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// C++ oracle for constant_temporary_identity_diff.carbon.

#include <cstdint>
#include <cstdio>

static void Print(std::int32_t n) { std::printf("%d\n", n); }

struct Counter {
  std::int32_t n;
  std::int32_t step;
  std::int32_t Increment() {
    n += step;
    return n;
  }
  Counter* Address() { return this; }
  bool IsLarge() const { return n > 3; }
  ~Counter() { Print(-n); }
};

struct Pair {
  Counter first;
  Counter second;
};

static std::int32_t AreSame(Counter* a, Counter* b) {
  a->n += 100;
  return a == b ? 1 : b->n;
}

static std::int32_t CountSame(std::int32_t depth, Counter* outer) {
  if (depth == 0) {
    return 0;
  }
  // Unlike in Carbon, the order of the operands of `+` is not specified.
  Counter&& first = Counter{1, 2};
  std::int32_t same = AreSame(first.Address(), outer);
  Counter&& second = Counter{1, 2};
  return same + CountSame(depth - 1, second.Address());
}

static std::int32_t Choose(bool condition) {
  return condition ? Counter{5, 1}.Increment() : Counter{9, 1}.Increment();
}

static Counter Return() { return Counter{6, 1}; }

int main() {
  {
    Counter&& a = Counter{1, 2};
    Counter&& b = Counter{1, 2};
    Print(AreSame(a.Address(), b.Address()));
  }
  {
    Counter&& a = Counter{1, 2};
    Counter&& b = Counter{7, 2};
    Print(AreSame(a.Address(), b.Address()));
  }
  Counter outer = {1, 2};
  Print(CountSame(3, &outer));

  for (std::int32_t i = 0; i < 3; ++i) {
    Print(Counter{1, 2}.Increment() + i * 10);
  }
  std::int32_t i = 0;
  while (Counter{2, 1}.Increment() + i < 6) {
    i += 1;
  }
  Print(i);

  Print(Choose(true));
  Print(Choose(false));
  if (Counter{4, 0}.IsLarge() && Counter{3, 0}.IsLarge()) {
    Print(0);
  }

  Print(Pair{{1, 1}, {1, 1}}.second.Increment());
  Print(Return().Increment());
  Counter returned_value = Return();
  Print(returned_value.Increment());

  // Nothing but the destructor uses these.
  Counter{20, 1};
  const Counter& kept = Counter{21, 1};
  Print(kept.n);
  return 0;
}
