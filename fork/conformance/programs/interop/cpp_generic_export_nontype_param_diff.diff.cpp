// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 reference oracle for cpp_generic_export_nontype_param_diff.carbon.

#include <cstdio>

namespace {

template <int N>
auto Constant() -> int {
  return N;
}

template <bool B>
auto Flag() -> int {
  return B ? 11 : 22;
}

struct Box {
  int v;
  auto AddVal(int n) const -> int { return v + n; }
};

template <int N, typename T>
auto ApplyOffset(T x) -> int {
  return x.AddVal(N);
}

template <typename T, int N>
auto Pick(T x, T y) -> T {
  return N > 0 ? x : y;
}

template <int N>
auto AddExplicit(int x) -> int {
  return x + N;
}

template <int N>
struct Fixed {
  int a[N];
};

using Fixed4 = Fixed<4>;

auto TestConstants() -> int {
  return Constant<3>() + Constant<0>() + Constant<-7>();
}

auto TestFlags() -> int { return Flag<true>() * 100 + Flag<false>(); }

auto TestMixed() -> int {
  Box b{32};
  int r1 = ApplyOffset<10>(b);
  int r2 = Pick<int, 1>(100, 200);
  int r3 = Pick<int, 0>(100, 200);
  int r4 = AddExplicit<5>(40);
  return r1 + r2 + r3 + r4;
}

auto TestFixedClasses() -> int {
  Fixed<3> f;
  f.a[0] = 10;
  f.a[1] = 20;
  f.a[2] = 30;
  Fixed4 g;
  g.a[0] = 1;
  g.a[1] = 2;
  g.a[2] = 3;
  g.a[3] = 4;
  return f.a[0] + f.a[1] + f.a[2] + g.a[0] + g.a[1] + g.a[2] + g.a[3] +
         static_cast<int>(sizeof(f) + sizeof(g));
}

}  // namespace

auto main() -> int {
  std::printf("%d\n", TestConstants());
  std::printf("%d\n", TestFlags());
  std::printf("%d\n", TestMixed());
  std::printf("%d\n", TestFixedClasses());
  return 0;
}
