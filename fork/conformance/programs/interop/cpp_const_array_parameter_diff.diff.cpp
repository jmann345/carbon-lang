// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_const_array_parameter_diff.carbon.

#include <cstdio>
#include <iterator>

static int Sum(const int (&a)[3]) { return a[0] + a[1] + a[2]; }
static int Trace(const int (&m)[2][2]) { return m[0][0] * 10 + m[1][1]; }
static int Deref(int* const (&a)[2]) { return *a[0] * 10 + *a[1]; }
static int Count(const int (&)[2]) { return 2; }
static int Count(const int (&)[3]) { return 3; }
template <class T, unsigned long N>
static int Length(const T (&)[N]) {
  return N;
}
struct Scale {
  explicit Scale(const int (&a)[2]) : low(a[0]), high(a[1]) {}
  int Apply(const int (&a)[2]) const { return low * a[0] + high * a[1]; }
  int low;
  int high;
};

auto main() -> int {
  int pair[2] = {4, 5};
  int triple[3] = {1, 2, 3};
  std::printf("%d\n", Sum(triple));
  int square[2][2] = {{6, 0}, {0, 7}};
  std::printf("%d\n", Trace(square));
  int* pointers[2] = {&pair[0], &pair[1]};
  std::printf("%d\n", Deref(pointers));
  std::printf("%d\n", Count(pair));
  std::printf("%d\n", Count(triple));
  std::printf("%d\n", Length(pair));
  std::printf("%d\n", Length(pointers));
  std::printf("%d\n", static_cast<int>(std::size(triple)));
  Scale scale(pair);
  std::printf("%d\n", scale.Apply(pair));

  std::printf("%d\n", Sum({7, 8, 9}));
  std::printf("%d\n", Trace({{1, 2}, {3, 4}}));
  Scale tenths({10, 1});
  std::printf("%d\n", tenths.Apply({3, 6}));
  return 0;
}
