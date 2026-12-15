// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_assign_with_generic_diff.carbon. A Carbon value
// argument is a `const` object to C++, so each generic assignment of a
// `Counted` is a copy assignment from a `const Counted&`.

#include <cstdio>

struct Tally {
  int copies = 0;
  int moves = 0;
  int ints = 0;
};
inline Tally tally;

struct Counted {
  int value;

  explicit Counted(int v) : value(v) {}
  Counted(const Counted&) = default;
  Counted(Counted&&) = default;

  auto operator=(const Counted& other) -> Counted& {
    value = other.value;
    ++tally.copies;
    return *this;
  }
  auto operator=(Counted&& other) -> Counted& {
    value = other.value;
    ++tally.moves;
    return *this;
  }
  auto operator=(int n) -> Counted& {
    value = n;
    ++tally.ints;
    return *this;
  }

  static auto Make(int v) -> Counted { return Counted(v); }
};

struct CarbonBox {
  int v;
  int assigns;
  static auto Make(int x) -> CarbonBox { return CarbonBox{x, 0}; }
  auto AssignFrom(const CarbonBox& other) -> void {
    v = other.v;
    assigns = assigns + 1;
  }
};

template <typename T>
static auto AssignSame(T& dst, const T& src) -> void {
  dst = src;
}

auto main() -> int {
  auto a = Counted::Make(1);
  auto b = Counted::Make(2);

  AssignSame(a, b);
  std::printf("%d\n", a.value);

  AssignSame(a, Counted::Make(7));
  std::printf("%d\n", a.value);

  const int n = 42;
  a = n;
  std::printf("%d\n", a.value);

  auto c1 = CarbonBox::Make(3);
  auto c2 = CarbonBox::Make(9);
  c1.AssignFrom(c2);
  std::printf("%d\n", c1.v);

  std::printf("%d\n", tally.copies);
  std::printf("%d\n", tally.moves);
  std::printf("%d\n", tally.ints);
  std::printf("%d\n", c1.assigns);
  return 0;
}
