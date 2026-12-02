// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for generics/checked_generics_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct Vec2 {
  int x;
  int y;
};

static auto TransformApply(int self, int k) -> int {
  return (self * 3 + k) % 10007;
}

static auto MeasureScore(int self) -> int { return self * 2 + 5; }

static auto TransformApply(Vec2 self, int k) -> Vec2 {
  int nx = (self.x + self.y + k) % 5003;
  int ny = (self.x * 2 - self.y + k) % 5003;
  return {nx, ny};
}

static auto MeasureScore(Vec2 self) -> int { return self.x * 5 - self.y * 3; }

template <typename T>
static auto ApplyTwice(T x, int a, int b) -> T {
  T first = TransformApply(x, a);
  return TransformApply(first, b);
}

template <typename T>
static auto PipelineScore(T x, int a, int b) -> int {
  T evolved = ApplyTwice(x, a, b);
  return MeasureScore(evolved);
}

auto main() -> int {
  int state = 5821;
  int num = 17;
  Vec2 vec = {9, 4};
  int acc_i = 0;
  int acc_v = 0;

  for (int i = 0; i < 16; ++i) {
    state = StepSeed(state);
    int a = (state % 43) + 1;
    state = StepSeed(state);
    int b = (state % 37) + 2;

    num = ApplyTwice(num, a, b);
    vec = ApplyTwice(vec, a, b);
    int si = PipelineScore(num, a, b);
    int sv = PipelineScore(vec, a, b);
    acc_i = (acc_i + si) % 1000003;
    acc_v = (acc_v + sv) % 1000003;

    if (i % 4 == 3) {
      std::printf("%d\n", si);
      std::printf("%d\n", sv);
    }
  }

  std::printf("%d\n", acc_i);
  std::printf("%d\n", acc_v);
  std::printf("%d\n", vec.x);
  std::printf("%d\n", vec.y);
  return 0;
}
