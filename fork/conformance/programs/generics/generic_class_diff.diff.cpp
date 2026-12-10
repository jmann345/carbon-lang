// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for generics/generic_class_diff.carbon.

#include <cstdint>
#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

template <typename T>
struct Pair {
  T first;
  T second;

  auto First() const -> T { return first; }
  auto Second() const -> T { return second; }
  auto Swapped() const -> Pair<T> { return {second, first}; }
};

template <typename T>
static auto MakePair(T a, T b) -> Pair<T> {
  return {a, b};
}

template <typename T>
static auto Select(bool cond, T a, T b) -> T {
  if (cond) {
    return a;
  }
  return b;
}

struct Tag {
  int id;
  int weight;
};

auto main() -> int {
  int state = 8191;
  int sum_i32 = 0;
  std::int64_t sum_i64 = 0;
  int true_count = 0;
  int tag_sum = 0;

  for (int i = 0; i < 16; ++i) {
    state = StepSeed(state);
    int a = state % 251;
    state = StepSeed(state);
    int b = state % 241;

    Pair<int> pi = MakePair(a, b);
    if (a > b) {
      pi = pi.Swapped();
    }
    int chosen_i = Select(i % 2 == 0, pi.First(), pi.Second());
    sum_i32 += chosen_i;

    std::int64_t big_a =
        static_cast<std::int64_t>(a) * 100000 + static_cast<std::int64_t>(i);
    std::int64_t big_b = static_cast<std::int64_t>(b) * 100000 + 7;
    Pair<std::int64_t> pl = MakePair(big_a, big_b);
    Pair<std::int64_t> swapped_l = pl.Swapped();
    sum_i64 += Select(a % 3 == 0, swapped_l.First(), swapped_l.Second());

    Pair<bool> pb = MakePair(a % 2 == 0, b % 2 == 1);
    if (Select(i % 3 == 0, pb.First(), pb.Swapped().First())) {
      ++true_count;
    }

    Tag t1 = {a, i + 1};
    Tag t2 = {b, i + 3};
    Pair<Tag> pt = MakePair(t1, t2);
    Tag picked = Select(a < b, pt.First(), pt.Swapped().First());
    tag_sum += picked.id * picked.weight;

    if (i % 4 == 3) {
      std::printf("%d\n", sum_i32);
      std::printf("%d\n", static_cast<int>(sum_i64 % 1000003));
    }
  }

  std::printf("%d\n", sum_i32);
  std::printf("%d\n", static_cast<int>(sum_i64 % 1000003));
  std::printf("%d\n", true_count);
  std::printf("%d\n", tag_sum);
  return 0;
}
