// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_operator_import_assignment_diff.carbon.

#include <cstdio>

struct Cell {
  int value;
  int int_assigns;
  int copy_assigns;
  int move_assigns;
  int add_assigns;
  int incs;

  explicit Cell(int v)
      : value(v),
        int_assigns(0),
        copy_assigns(0),
        move_assigns(0),
        add_assigns(0),
        incs(0) {}
  Cell(const Cell&) = default;
  Cell(Cell&&) = default;

  static auto Make(int v) -> Cell { return Cell(v); }

  auto operator=(int n) -> Cell& {
    value = n;
    int_assigns = int_assigns + 1;
    return *this;
  }

  auto operator=(const Cell& other) -> Cell& {
    value = other.value;
    copy_assigns = copy_assigns + 1;
    return *this;
  }

  auto operator=(Cell&& other) -> Cell& {
    value = other.value + 1000;
    move_assigns = move_assigns + 1;
    return *this;
  }

  auto operator+=(int n) -> Cell& {
    value = value + n;
    add_assigns = add_assigns + 1;
    return *this;
  }

  auto operator++() -> Cell& {
    value = value + 1;
    incs = incs + 1;
    return *this;
  }
};

struct RefQual {
  int value;
  int assigns;

  explicit RefQual(int v) : value(v), assigns(0) {}
  RefQual(const RefQual&) = default;
  RefQual(RefQual&&) = default;

  static auto Make(int v) -> RefQual { return RefQual(v); }

  auto operator=(int n) & -> RefQual& {
    value = n * 3 + 1;
    assigns = assigns + 1;
    return *this;
  }
};

static auto NextStep(int& state) -> int {
  state = (state * 73 + 19) % 251;
  return state;
}

template <typename U, typename T>
static auto AssignWithGeneric(T& dst, const U& src) -> void {
  dst = src;
}

template <typename T>
static auto AssignSame(T& dst, const T& src) -> void {
  dst = src;
}

template <typename U, typename T>
static auto AddAssignGeneric(T& dst, const U& src) -> void {
  dst += src;
}

template <typename T>
static auto IncGeneric(T& dst) -> void {
  ++dst;
}

auto main() -> int {
  int seed = 17;
  Cell c1 = Cell::Make(NextStep(seed));
  Cell c2 = Cell::Make(NextStep(seed));
  RefQual rq = RefQual::Make(NextStep(seed));

  for (int i = 0; i < 4; ++i) {
    const int a = NextStep(seed);
    const int b = NextStep(seed);

    c1 = a;
    rq = a;
    std::printf("%d\n", c1.value);
    std::printf("%d\n", rq.value);

    c2 = c1;
    const Cell snap = Cell::Make(b);
    c1 = snap;
    std::printf("%d\n", c2.value);
    std::printf("%d\n", c1.value);

    c1 = Cell::Make(a + b);
    std::printf("%d\n", c1.value);

    AssignWithGeneric(c1, b);
    AssignWithGeneric(rq, b);
    AssignSame(c2, c1);
    AddAssignGeneric(c2, a);
    IncGeneric(c2);
    std::printf("%d\n", c1.value);
    std::printf("%d\n", c2.value);
    std::printf("%d\n", rq.value);
  }

  std::printf("%d\n", c1.int_assigns);
  std::printf("%d\n", c1.copy_assigns);
  std::printf("%d\n", c1.move_assigns);
  std::printf("%d\n", c2.copy_assigns);
  std::printf("%d\n", c2.add_assigns);
  std::printf("%d\n", c2.incs);
  std::printf("%d\n", rq.assigns);
  return 0;
}
