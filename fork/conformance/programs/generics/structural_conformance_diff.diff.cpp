// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for generics/structural_conformance_diff.carbon.

#include <cstdio>
#include <type_traits>
#include <utility>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct LinearBox {
  int w;
  int b;

  auto Weight() const -> int { return w; }
  auto Bias() const -> int { return b; }
};

struct ScaledBox {
  int k;

  auto Weight() const -> int { return k * 2 + 1; }
  auto Bias() const -> int { return k % 11; }
};

struct PartialBox {
  int w;

  auto Weight() const -> int { return w; }
};

template <typename T, typename = void>
struct IsMetric : std::false_type {};

template <typename T>
struct IsMetric<T, std::void_t<decltype(std::declval<const T&>().Weight()),
                               decltype(std::declval<const T&>().Bias())>>
    : std::true_type {};

template <typename T>
static auto EvalMetric(const T& x, int scale) -> int {
  if constexpr (IsMetric<T>::value) {
    return x.Weight() * scale + x.Bias();
  } else {
    return -(scale * 3 + 5);
  }
}

template <typename T>
static auto DirectMetric(const T& x, int scale) -> int {
  return x.Weight() * scale - x.Bias();
}

template <typename U>
static auto CheckedForward(const U& x, int scale) -> int {
  return DirectMetric(x, scale);
}

auto main() -> int {
  int state = 6151;
  int acc_eval = 0;
  int acc_fwd = 0;

  for (int i = 0; i < 16; ++i) {
    state = StepSeed(state);
    int w = (state % 29) + 1;
    int b = state % 17;
    int scale = (i % 5) + 1;

    LinearBox lb = {w, b};
    ScaledBox sb = {w + b};
    PartialBox pb = {w};

    int e1 = EvalMetric(lb, scale);
    int e2 = EvalMetric(sb, scale);
    int e3 = EvalMetric(pb, scale);
    acc_eval += e1 + e2 + e3;

    int f1 = CheckedForward(lb, scale);
    int f2 = CheckedForward(sb, scale);
    acc_fwd += f1 + f2;

    if (i % 4 == 3) {
      std::printf("%d\n", e1);
      std::printf("%d\n", e2);
      std::printf("%d\n", e3);
    }
  }

  std::printf("%d\n", acc_eval);
  std::printf("%d\n", acc_fwd);
  return 0;
}
