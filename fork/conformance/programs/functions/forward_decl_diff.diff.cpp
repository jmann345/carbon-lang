// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for functions/forward_decl_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int;
static auto EvenStep(int n, int acc) -> int;
static auto OddStep(int n, int acc) -> int;

struct Ledger {
  static auto Make(int init) -> Ledger;
  auto Apply(int delta) -> void;
  auto Summary() const -> int;

  int total;
  int count;
};

auto Ledger::Make(int init) -> Ledger { return {init, 0}; }

auto Ledger::Apply(int delta) -> void {
  total = (total * 3 + delta) % 100003;
  ++count;
}

auto Ledger::Summary() const -> int { return total + count * 17; }

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

static auto EvenStep(int n, int acc) -> int {
  if (n <= 0) {
    return acc;
  }
  return OddStep(n - 1, (acc + n * 2) % 50021);
}

static auto OddStep(int n, int acc) -> int {
  if (n <= 0) {
    return acc + 1;
  }
  return EvenStep(n - 1, (acc + n * 3 + 1) % 50021);
}

auto main() -> int {
  int state = 2718;
  Ledger ledger = Ledger::Make(19);

  for (int i = 0; i < 16; ++i) {
    state = StepSeed(state);
    int depth = (state % 18) + 2;
    int init_acc = state % 31;
    int out =
        (state % 2 == 0) ? EvenStep(depth, init_acc) : OddStep(depth, init_acc);
    ledger.Apply(out);
    if (i % 4 == 3) {
      std::printf("%d\n", out);
      std::printf("%d\n", ledger.Summary());
    }
  }

  std::printf("%d\n", ledger.total);
  std::printf("%d\n", ledger.count);
  return 0;
}
