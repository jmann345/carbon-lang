// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for types/inheritance_diff.carbon.

#include <cstdio>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct Account {
  int balance;
  int tx_count;

  auto Deposit(int amount) -> void {
    balance += amount;
    ++tx_count;
  }

  auto Balance() const -> int { return balance; }
};

struct Savings : Account {
  int rate_pct;

  auto Accrue() -> void {
    int interest = (balance * rate_pct) / 100;
    Deposit(interest);
  }
};

struct Checking : Account {
  int fee;

  auto Withdraw(int amount) -> void { Deposit(-(amount + fee)); }
};

static auto ApplyAdjustment(Account* acc, int delta) -> int {
  acc->Deposit(delta);
  return acc->Balance();
}

auto main() -> int {
  Savings savings{{250, 0}, 4};
  Checking checking{{600, 0}, 3};

  int state = 1337;
  for (int i = 0; i < 20; ++i) {
    state = StepSeed(state);
    int kind = state % 4;
    int amt = (state % 35) + 5;
    if (kind == 0) {
      savings.Deposit(amt);
    } else if (kind == 1) {
      savings.Accrue();
    } else if (kind == 2) {
      checking.Withdraw(amt);
    } else {
      int adj = (state % 19) - 9;
      std::printf("%d\n", ApplyAdjustment(&savings, adj));
      std::printf("%d\n", ApplyAdjustment(&checking, -adj));
    }
  }

  std::printf("%d\n", savings.Balance());
  std::printf("%d\n", savings.balance);
  std::printf("%d\n", savings.balance);
  std::printf("%d\n", savings.tx_count);
  std::printf("%d\n", checking.Balance());
  std::printf("%d\n", checking.tx_count);
  std::printf("%d\n", savings.rate_pct + checking.fee);
  return 0;
}
