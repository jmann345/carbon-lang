// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for stdlib/pointers_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

static auto SwapInts(int* a, int* b) -> void {
  int tmp = *a;
  *a = *b;
  *b = tmp;
}

static auto SelectPtr(bool choose_first, int* a, int* b) -> int* {
  if (choose_first) {
    return a;
  }
  return b;
}

struct Node {
  int left;
  int right;

  auto Mix(int k) -> int {
    int next_left = (left + right + k) % 10007;
    right = (right * 2 + left + 1) % 10007;
    left = next_left;
    return left - right;
  }
};

static auto MutateNode(Node* p, int k) -> int {
  p->left += k;
  return p->Mix(k);
}

auto main() -> int {
  int state = 4999;

  int nums[8] = {0};
  for (int i = 0; i < 8; ++i) {
    state = StepSeed(state);
    nums[i] = (state % 503) - 250;
  }

  for (int i = 0; i < 8; ++i) {
    for (int j = i + 1; j < 8; ++j) {
      if (nums[j] < nums[i]) {
        SwapInts(&nums[i], &nums[j]);
      }
    }
  }
  for (int v : nums) {
    std::printf("%d\n", v);
  }

  int x = 10;
  int y = 25;
  int* px_alias = &x;
  for (int step = 0; step < 12; ++step) {
    state = StepSeed(state);
    int* target = SelectPtr(state % 2 == 0, &x, &y);
    *target += (state % 19) + 1;
    if (step % 3 == 0) {
      *px_alias -= 2;
    }
  }
  std::printf("%d\n", x);
  std::printf("%d\n", y);

  Node node = {7, 13};
  Node* np = &node;
  int acc = 0;
  for (int k = 0; k < 10; ++k) {
    state = StepSeed(state);
    acc += MutateNode(np, state % 31);
  }
  std::printf("%d\n", np->left);
  std::printf("%d\n", np->right);
  std::printf("%d\n", acc);
  return 0;
}
