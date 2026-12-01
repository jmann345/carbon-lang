// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for control_flow/conditions_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

static auto Probe(int* hits, bool cond) -> bool {
  *hits += 1;
  return cond;
}

static auto Classify(int n, int* hits) -> int {
  if (n == 0) {
    return 100;
  }

  if (Probe(hits, n < 0) && Probe(hits, n % 2 == 0)) {
    return -n + 10;
  } else if (Probe(hits, n > 50) || Probe(hits, n % 7 == 0)) {
    int inner = n > 0 ? n * 2 : -n * 3;
    int adj = !(n % 5 == 0) ? inner + 1 : inner - 1;
    return adj;
  } else {
    int mag = n < 0 ? -n : n;
    if (Probe(hits, mag > 20) && !Probe(hits, mag % 3 == 0)) {
      return mag + 40;
    }
    return mag - 5;
  }
}

auto main() -> int {
  int state = 9103;
  int hits = 0;
  int acc = 0;

  for (int i = 0; i < 40; ++i) {
    state = StepSeed(state);
    int num = i == 17 ? 0 : (state % 201) - 100;
    int res = Classify(num, &hits);
    acc = (acc * 3 + res) % 1000003;
    if (i % 8 == 7) {
      std::printf("%d\n", res);
      std::printf("%d\n", hits);
    }
  }

  std::printf("%d\n", acc);
  std::printf("%d\n", hits);
  return 0;
}
