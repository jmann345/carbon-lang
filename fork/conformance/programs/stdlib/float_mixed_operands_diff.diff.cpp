// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for float_mixed_operands_diff.carbon.

#include <array>
#include <cstdint>
#include <cstdio>

static auto PrintScaled(double x) -> void {
  std::printf("%d\n", static_cast<int>(x * 1024));
}

static auto ToFahrenheit(double celsius) -> double {
  return celsius * 1.75 + 32;
}

static auto SquareRoot(double x) -> double {
  if (x <= 0) {
    return 0.0;
  }
  double guess = x / 2.0;
  for (int i = 0; i < 40; ++i) {
    guess = 0.5 * (guess + x / guess);
  }
  return guess;
}

static auto Mean(const std::array<double, 4>& values, int count) -> double {
  double sum = 0.0;
  for (int i = 0; i < count; ++i) {
    sum += values[i];
  }
  return sum / count;
}

static auto Polynomial(float x) -> float {
  return ((3 * x - 2) * x + 1.0F) * x - 5;
}

static auto Classify(double x) -> int {
  if (x < -1.0) {
    return -1;
  }
  if (1.0 < x) {
    return 1;
  }
  if (x == 0) {
    return 0;
  }
  return 2;
}

auto main() -> int {
  PrintScaled(ToFahrenheit(20.5));
  PrintScaled(SquareRoot(144.0));
  PrintScaled(SquareRoot(-4.0));
  PrintScaled(Mean({1.5, 2.25, 3.0, 9.25}, 4));
  PrintScaled(Mean({1.5, 2.25, 3.0, 9.25}, 2));
  PrintScaled(Polynomial(1.5F));
  PrintScaled(Polynomial(-0.5F));

  std::printf("%d\n", Classify(-1.5));
  std::printf("%d\n", Classify(1.5));
  std::printf("%d\n", Classify(0.0));
  std::printf("%d\n", Classify(1.0));

  double total = 100.0;
  const float single = 0.25F;
  const uint8_t small = 3;
  total -= 1;
  total *= 0.5;
  total += single;
  total /= small;
  std::printf("%d\n", static_cast<int>(total));
  PrintScaled(single * small - total * 0);
  if (single < total && total != 16 && 17 > total) {
    std::printf("1\n");
  }
  return 0;
}
