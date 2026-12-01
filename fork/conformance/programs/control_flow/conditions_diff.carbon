// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// EXPECT-EXIT: 0
//
// Differential pair: conditions_diff.diff.cpp is the equivalent C++17 program.
// Exercises nested `if`/`else if`/`else`, `if ... then ... else` expressions,
// early returns, and short-circuit `and`/`or`/`not` with an observable
// side-effect counter over a runtime LCG sweep.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn Probe(hits: i32*, cond: bool) -> bool {
  *hits += 1;
  return cond;
}

fn Classify(n: i32, hits: i32*) -> i32 {
  if (n == 0) {
    return 100;
  }

  if (Probe(hits, n < 0) and Probe(hits, n % 2 == 0)) {
    return -n + 10;
  } else if (Probe(hits, n > 50) or Probe(hits, n % 7 == 0)) {
    let inner: i32 = if n > 0 then n * 2 else -n * 3;
    let adj: i32 = if not (n % 5 == 0) then inner + 1 else inner - 1;
    return adj;
  } else {
    let mag: i32 = if n < 0 then -n else n;
    if (Probe(hits, mag > 20) and not Probe(hits, mag % 3 == 0)) {
      return mag + 40;
    }
    return mag - 5;
  }
}

fn Run() -> i32 {
  var state: i32 = 9103;
  var hits: i32 = 0;
  var acc: i32 = 0;

  var i: i32 = 0;
  while (i < 40) {
    state = StepSeed(state);
    let num: i32 = if i == 17 then 0 else (state % 201) - 100;
    let res: i32 = Classify(num, &hits);
    acc = (acc * 3 + res) % 1000003;
    if (i % 8 == 7) {
      Core.Print(res);
      Core.Print(hits);
    }
    ++i;
  }

  Core.Print(acc);
  Core.Print(hits);
  return 0;
}
