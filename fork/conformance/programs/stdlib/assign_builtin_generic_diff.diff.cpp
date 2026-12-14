// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for assign_builtin_generic_diff.carbon.

#include <cstdint>
#include <cstdio>

template <typename T>
static auto AssignSame(T& dst, T src) -> void {
  dst = src;
}

template <typename T, typename U>
static auto AssignFrom(T& dst, U src) -> void {
  dst = src;
}

template <typename IntT>
static auto SetInt(IntT& dst, IntT src) -> void {
  dst = src;
}

template <typename T>
static auto SetPtr(T*& dst, T* src) -> void {
  dst = src;
}

static auto NextStep(int& state) -> int {
  state = (state * 53 + 29) % 251;
  return state;
}

static auto PrintBool(bool b) -> void { std::printf("%d\n", b ? 1 : 0); }

auto main() -> int {
  int seed = 7;

  int a = 0;
  AssignSame(a, NextStep(seed));
  std::printf("%d\n", a);

  int64_t wide = 0;
  AssignFrom(wide, a);
  std::printf("%d\n", static_cast<int>(wide + 1));

  uint8_t small = 0;
  AssignSame(small, static_cast<uint8_t>(200));
  std::printf("%d\n", static_cast<int>(small) + 55);

  SetInt(a, NextStep(seed));
  std::printf("%d\n", a);

  double f = 0.0;
  const double half = 1.5;
  const double three = 3.0;
  AssignSame(f, half);
  PrintBool(f + f == three);

  bool flag = false;
  AssignSame(flag, a > 0);
  PrintBool(flag);

  int x = NextStep(seed);
  int y = NextStep(seed);
  int* p = &x;
  AssignSame(p, &y);
  std::printf("%d\n", *p);
  SetPtr(p, &x);
  std::printf("%d\n", *p);

  *p = 5;
  std::printf("%d\n", x);
  a = y;
  wide = a;
  std::printf("%d\n", static_cast<int>(wide + 2));
  f = three;
  PrintBool(f == three);
  flag = !flag;
  PrintBool(flag);
  p = &y;
  std::printf("%d\n", *p);
  return 0;
}
