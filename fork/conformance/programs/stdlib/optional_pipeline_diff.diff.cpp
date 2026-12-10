// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for stdlib/optional_pipeline_diff.carbon.

#include <cstdio>
#include <optional>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

static auto CheckedDiv(int num, int den) -> std::optional<int> {
  if (den == 0) {
    return std::nullopt;
  }
  int q = num / den;
  return q;
}

static auto FilterEven(std::optional<int> opt) -> std::optional<int> {
  if (!opt.has_value()) {
    return std::nullopt;
  }
  int v = *opt;
  if (v % 2 != 0) {
    return std::nullopt;
  }
  return v * 3 + 2;
}

static auto ValueOr(std::optional<int> opt, int fallback) -> int {
  if (opt.has_value()) {
    return *opt;
  }
  return fallback;
}

struct Slots {
  int items[10];
};

static auto FindFirstAbove(Slots* slots, int threshold) -> int* {
  for (int i = 0; i < 10; ++i) {
    if (slots->items[i] > threshold) {
      return &slots->items[i];
    }
  }
  return nullptr;
}

auto main() -> int {
  int state = 5237;
  std::optional<int> prev = std::nullopt;
  int some_hits = 0;
  int less_hits = 0;
  int pipe_acc = 0;

  for (int i = 0; i < 24; ++i) {
    state = StepSeed(state);
    int num = (state % 199) - 99;
    int den = (state % 7) - 3;
    std::optional<int> cur = FilterEven(CheckedDiv(num, den));
    if (cur.has_value()) {
      ++some_hits;
    }
    if (prev < cur) {
      ++less_hits;
    }
    pipe_acc += ValueOr(cur, -5);
    prev = cur;
    if (i % 6 == 5) {
      std::printf("%d\n", pipe_acc);
      std::printf("%d\n", ValueOr(cur, -999));
    }
  }
  std::printf("%d\n", some_hits);
  std::printf("%d\n", less_hits);
  std::printf("%d\n", pipe_acc);

  Slots slots = {{0}};
  for (int k = 0; k < 10; ++k) {
    state = StepSeed(state);
    slots.items[k] = state % 100;
  }

  int found_count = 0;
  for (int step = 0; step < 12; ++step) {
    state = StepSeed(state);
    int thresh = state % 115;
    int* hit = FindFirstAbove(&slots, thresh);
    if (hit != nullptr) {
      ++found_count;
      *hit = (*hit) / 2;
    }
  }

  std::printf("%d\n", found_count);
  int slot_sum = 0;
  for (int v : slots.items) {
    slot_sum += v;
  }
  std::printf("%d\n", slot_sum);
  return 0;
}
