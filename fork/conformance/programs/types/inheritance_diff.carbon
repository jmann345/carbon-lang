// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
//
// Differential pair: inheritance_diff.diff.cpp is the equivalent C++17
// program. Exercises `base class` + `extend base:`, unqualified inherited
// field/method access, explicit `.base` subobject access, and implicit
// derived-to-base pointer conversions over a runtime LCG transaction stream.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

base class Account {
  var balance: i32;
  var tx_count: i32;

  fn Deposit(ref self, amount: i32) {
    self.balance += amount;
    ++self.tx_count;
  }

  fn Balance(self) -> i32 {
    return self.balance;
  }
}

class Savings {
  extend base: Account;
  var rate_pct: i32;

  fn Accrue(ref self) {
    let interest: i32 = (self.base.balance * self.rate_pct) / 100;
    self.Deposit(interest);
  }
}

class Checking {
  extend base: Account;
  var fee: i32;

  fn Withdraw(ref self, amount: i32) {
    self.Deposit(-(amount + self.fee));
  }
}

fn ApplyAdjustment(acc: Account*, delta: i32) -> i32 {
  acc->Deposit(delta);
  return acc->Balance();
}

fn Run() -> i32 {
  var savings: Savings = {.base = {.balance = 250, .tx_count = 0},
                          .rate_pct = 4};
  var checking: Checking = {.base = {.balance = 600, .tx_count = 0}, .fee = 3};

  var state: i32 = 1337;
  var i: i32 = 0;
  while (i < 20) {
    state = StepSeed(state);
    let kind: i32 = state % 4;
    let amt: i32 = (state % 35) + 5;
    if (kind == 0) {
      savings.Deposit(amt);
    } else if (kind == 1) {
      savings.Accrue();
    } else if (kind == 2) {
      checking.Withdraw(amt);
    } else {
      let adj: i32 = (state % 19) - 9;
      Core.Print(ApplyAdjustment(&savings, adj));
      Core.Print(ApplyAdjustment(&checking, -adj));
    }
    ++i;
  }

  Core.Print(savings.Balance());
  Core.Print(savings.balance);
  Core.Print(savings.base.balance);
  Core.Print(savings.tx_count);
  Core.Print(checking.Balance());
  Core.Print(checking.base.tx_count);
  Core.Print(savings.rate_pct + checking.fee);
  return 0;
}
