// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for control_flow/loops_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

static auto CollatzDigest(int start) -> int {
  int n = start;
  int steps = 0;
  int peak = n;
  while (n > 1) {
    ++steps;
    if (steps > 80) {
      break;
    }
    if (n % 2 == 0) {
      n = n / 2;
      continue;
    }
    n = n * 3 + 1;
    if (n > peak) {
      peak = n;
    }
  }
  return steps * 1000 + (peak % 997);
}

auto main() -> int {
  int state = 7717;
  int collatz_sum = 0;

  for (int i = 0; i < 12; ++i) {
    state = StepSeed(state);
    int seed_val = (state % 90) + 5;
    int d = CollatzDigest(seed_val);
    collatz_sum += d;
    if (i % 4 == 3) {
      std::printf("%d\n", d);
    }
  }
  std::printf("%d\n", collatz_sum);

  int grid_acc = 0;
  for (int row = 0; row < 10; ++row) {
    int col = 0;
    while (col < 10) {
      ++col;
      if ((row + col) % 3 == 0) {
        continue;
      }
      if (row * col > 32) {
        break;
      }
      grid_acc += row * 7 + col;
    }
  }
  std::printf("%d\n", grid_acc);

  state = StepSeed(state);
  int limit = (state % 15) + 8;
  int range_acc = 0;
  for (int k = 0; k < limit; ++k) {
    range_acc += k * k;
  }
  std::printf("%d\n", range_acc);

  int lo = (state % 7) + 2;
  int hi = lo + (state % 9) + 3;
  int inc_acc = 0;
  for (int k = lo; k <= hi; ++k) {
    if (k % 2 == 0) {
      inc_acc += k * 3;
    } else {
      inc_acc += k;
    }
  }
  std::printf("%d\n", inc_acc);

  int table[12] = {0};
  for (int idx = 0; idx < 12; ++idx) {
    state = StepSeed(state);
    table[idx] = (state % 101) - 50;
  }
  int arr_hash = 17;
  for (int v : table) {
    arr_hash = (arr_hash * 31 + v) % 1000003;
  }
  std::printf("%d\n", arr_hash);
  return 0;
}
