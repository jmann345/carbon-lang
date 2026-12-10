// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for stdlib/operator_conversion_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct Scaled {
  int value;
};

struct Score {
  int raw;

  Score(int v) : raw(v) {}

  explicit operator Scaled() const { return {raw * 3 + 5}; }

  auto operator==(const Score& other) const -> bool { return raw == other.raw; }
  auto operator!=(const Score& other) const -> bool { return raw != other.raw; }
  auto operator<(const Score& other) const -> bool { return raw < other.raw; }
  auto operator<=(const Score& other) const -> bool { return raw <= other.raw; }
  auto operator>(const Score& other) const -> bool { return raw > other.raw; }
  auto operator>=(const Score& other) const -> bool { return raw >= other.raw; }
  auto operator+(const Score& other) const -> Score {
    return Score(raw + other.raw);
  }
};

struct Ring4 {
  int data[4];

  static auto Make(int a, int b, int c, int d) -> Ring4 {
    return {{a, b, c, d}};
  }

  auto operator[](int subscript) const -> int { return data[subscript % 4]; }
};

static auto AcceptScore(Score s) -> int {
  Scaled sc = static_cast<Scaled>(s);
  return sc.value;
}

static auto BoolBit(bool b) -> int { return b ? 1 : 0; }

auto main() -> int {
  int state = 3571;
  int cmp_acc = 0;
  int sum_acc = 0;

  for (int i = 0; i < 16; ++i) {
    state = StepSeed(state);
    int x = (state % 41) - 20;
    state = StepSeed(state);
    int y = (state % 41) - 20;

    Score sa = x;
    Score sb = y;
    Score combined = sa + sb;
    Scaled scaled = static_cast<Scaled>(combined);
    int via_implicit = AcceptScore(x + y);

    int mask = BoolBit(sa == sb) + BoolBit(sa != sb) * 2 +
               BoolBit(sa < sb) * 4 + BoolBit(sa <= sb) * 8 +
               BoolBit(sa > sb) * 16 + BoolBit(sa >= sb) * 32;
    cmp_acc += mask * (i + 1);
    sum_acc += scaled.value + via_implicit;

    if (i % 4 == 3) {
      std::printf("%d\n", mask);
      std::printf("%d\n", scaled.value);
    }
  }

  Ring4 ring = Ring4::Make(state % 19, (state / 3) % 23, (state / 5) % 29,
                           (state / 7) % 31);
  int ring_acc = 0;
  for (int idx = 0; idx < 14; ++idx) {
    ring_acc += ring[idx] * (idx + 1);
  }

  std::printf("%d\n", cmp_acc);
  std::printf("%d\n", sum_acc);
  std::printf("%d\n", ring_acc);
  return 0;
}
