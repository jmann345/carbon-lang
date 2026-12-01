// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: separate declaration and definition
// EXPECT-EXIT: 0
//
// Differential pair: forward_decl_diff.diff.cpp is the equivalent C++17
// program. Exercises mutually recursive forward-declared free functions and
// out-of-line class method definitions (factory, `ref self` mutator, and
// value `self` reader) driven by a runtime LCG loop.

import Core library "io";

fn StepSeed(s: i32) -> i32;
fn EvenStep(n: i32, acc: i32) -> i32;
fn OddStep(n: i32, acc: i32) -> i32;

class Ledger {
  fn Make(init: i32) -> Ledger;
  fn Apply(ref self, delta: i32);
  fn Summary(self) -> i32;

  var total: i32;
  var count: i32;
}

fn Ledger.Make(init: i32) -> Ledger {
  return {.total = init, .count = 0};
}

fn Ledger.Apply(ref self, delta: i32) {
  self.total = (self.total * 3 + delta) % 100003;
  ++self.count;
}

fn Ledger.Summary(self) -> i32 {
  return self.total + self.count * 17;
}

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn EvenStep(n: i32, acc: i32) -> i32 {
  if (n <= 0) {
    return acc;
  }
  return OddStep(n - 1, (acc + n * 2) % 50021);
}

fn OddStep(n: i32, acc: i32) -> i32 {
  if (n <= 0) {
    return acc + 1;
  }
  return EvenStep(n - 1, (acc + n * 3 + 1) % 50021);
}

fn Run() -> i32 {
  var state: i32 = 2718;
  var ledger: Ledger = Ledger.Make(19);

  var i: i32 = 0;
  while (i < 16) {
    state = StepSeed(state);
    let depth: i32 = (state % 18) + 2;
    let init_acc: i32 = state % 31;
    let out: i32 = if state % 2 == 0 then EvenStep(depth, init_acc)
                                     else OddStep(depth, init_acc);
    ledger.Apply(out);
    if (i % 4 == 3) {
      Core.Print(out);
      Core.Print(ledger.Summary());
    }
    ++i;
  }

  Core.Print(ledger.total);
  Core.Print(ledger.count);
  return 0;
}
