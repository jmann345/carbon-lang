// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for pointer_eq_diff.carbon.

#include <cstdio>
#include <optional>

struct Node {
  int value;
};

static auto NextStep(int& state) -> int {
  state = (state * 59 + 17) % 251;
  return state;
}

static auto BoolToInt(bool b) -> int { return b ? 1 : 0; }

template <typename T>
static auto GenericEq(const T& a, const T& b) -> int {
  return BoolToInt(a == b) * 10 + BoolToInt(a != b);
}

auto main() -> int {
  int seed = 23;
  int arr[4] = {
      NextStep(seed),
      NextStep(seed),
      NextStep(seed),
      NextStep(seed),
  };
  arr[2] = arr[0];

  Node n1{arr[0]};
  Node n2{arr[0]};

  for (int i = 0; i < 4; ++i) {
    const int idx = NextStep(seed) % 4;
    int* p_i = &arr[i];
    int* p_idx = &arr[idx];
    const int* cp_i = p_i;
    const int* cp_idx = p_idx;

    std::printf("%d\n", BoolToInt(p_i == p_idx));
    std::printf("%d\n", BoolToInt(p_i != p_idx));
    std::printf("%d\n", BoolToInt(cp_i == cp_idx));
    std::printf("%d\n", BoolToInt(cp_i != cp_idx));
    std::printf("%d\n", GenericEq(p_i, p_idx));

    const std::optional<int*> opt_i(p_i);
    const std::optional<int*> opt_idx(p_idx);
    const std::optional<int*> opt_none;
    std::printf("%d\n", GenericEq(opt_i, opt_idx));
    std::printf("%d\n", GenericEq(opt_i, opt_none));
    std::printf("%d\n", GenericEq(opt_none, std::optional<int*>()));
  }

  std::printf("%d\n", GenericEq(&n1, &n1));
  std::printf("%d\n", GenericEq(&n1, &n2));
  std::printf("%d\n", GenericEq(&arr[0], &arr[2]));
  return 0;
}
