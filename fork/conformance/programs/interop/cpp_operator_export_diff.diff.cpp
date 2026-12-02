// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential C++17 equivalent of cpp_operator_export_diff.carbon.

#include <cstdio>

struct Num {
  int v;
  static auto Make(int n) -> Num { return Num{n}; }

  auto operator+(const Num& other) const -> Num { return Make(v + other.v); }
  auto operator+(int other) const -> Num { return Make(v + other); }
  auto operator-(const Num& other) const -> Num { return Make(v - other.v); }
  auto operator-() const -> Num { return Make(-v); }
  auto operator*(const Num& other) const -> Num { return Make(v * other.v); }
  auto operator/(const Num& other) const -> Num { return Make(v / other.v); }
  auto operator%(const Num& other) const -> Num { return Make(v % other.v); }
  auto operator&(const Num& other) const -> Num { return Make(v & other.v); }
  auto operator|(const Num& other) const -> Num { return Make(v | other.v); }
  auto operator^(const Num& other) const -> Num { return Make(v ^ other.v); }
  auto operator<<(int shift) const -> Num { return Make(v << shift); }
  auto operator>>(int shift) const -> Num { return Make(v >> shift); }
  auto operator~() const -> Num { return Make(~v); }
  auto operator+=(const Num& other) -> Num& {
    v += other.v;
    return *this;
  }
  auto operator-=(const Num& other) -> Num& {
    v -= other.v;
    return *this;
  }
  auto operator*=(const Num& other) -> Num& {
    v *= other.v;
    return *this;
  }
  auto operator++() -> Num& {
    v += 1;
    return *this;
  }
  auto operator--() -> Num& {
    v -= 1;
    return *this;
  }
  auto operator==(const Num& other) const -> bool { return v == other.v; }
  auto operator!=(const Num& other) const -> bool { return !(*this == other); }
  auto operator<(const Num& other) const -> bool { return v < other.v; }
  auto operator<=(const Num& other) const -> bool { return v <= other.v; }
  auto operator>(const Num& other) const -> bool { return v > other.v; }
  auto operator>=(const Num& other) const -> bool { return v >= other.v; }
};

struct Triple {
  int a;
  int b;
  int c;
  static auto Make(int a, int b, int c) -> Triple { return Triple{a, b, c}; }
  auto operator[](int idx) const -> int {
    if (idx == 0) {
      return a;
    }
    if (idx == 1) {
      return b;
    }
    return c;
  }
};

volatile int g_seed = 6;
auto Seed(int delta) -> int { return g_seed + delta; }

auto main() -> int {
  const int s1 = Seed(4);
  const int s2 = Seed(-3);
  const int s3 = Seed(1);

  Num a = Num::Make(s1);
  Num b = Num::Make(s2);
  std::printf("%d\n", (a + b).v + (a + 5).v + (a - b).v + (-a).v + (a * b).v +
                          (a / b).v + (a % b).v);

  Num x = Num::Make(s1);
  Num y = Num::Make(s3);
  std::printf("%d\n", (x & y).v + (x | y).v + (x ^ y).v + (x << 2).v +
                          (x >> 1).v + (~y).v);

  Num m = Num::Make(s1);
  (m += b) += Num::Make(2);
  m -= Num::Make(4);
  m *= Num::Make(2);
  ++(++m);
  --m;
  std::printf("%d\n", m.v);

  Num a_copy = Num::Make(s1);
  int mask = 0;
  if (a == a_copy) {
    mask += 1;
  }
  if (a != b) {
    mask += 2;
  }
  if (b < a) {
    mask += 4;
  }
  if (a <= a_copy) {
    mask += 8;
  }
  if (a > b) {
    mask += 16;
  }
  if (a >= b) {
    mask += 32;
  }
  if (a < b) {
    mask += 64;
  }
  if (a != a_copy) {
    mask += 128;
  }
  std::printf("%d\n", mask);

  Triple t = Triple::Make(s1, s2, s3);
  std::printf("%d\n", t[0] * 100 + t[1] * 10 + t[2]);

  Num c1 = Num::Make(s1) + Num::Make(s2);
  Num c2 = Num::Make(s1) + 5;
  std::printf("%d\n", c1.v + c2.v);
  return 0;
}
