// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
//
// Differential pair: if_let_let_else_diff.diff.cpp is the equivalent C++17
// program. Exercises `if (let ...)`, `let ... else`, `var ... else`, and
// `while (let ...)` over a runtime LCG stream of multi-alternative `choice`
// values.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

choice Token {
  Num(v: i32),
  Neg(v: i32),
  End
}

fn MakeToken(seed: i32) -> Token {
  let tag: i32 = seed % 5;
  let mag: i32 = (seed % 73) + 1;
  if (tag == 0 or tag == 1) {
    return Token.Num(mag);
  } else if (tag == 2 or tag == 3) {
    return Token.Neg(mag);
  }
  return Token.End;
}

fn EvalIfLet(tok: Token) -> i32 {
  if (let .Num(n: i32) = tok) {
    return n * 3 + 1;
  } else {
    if (let .Neg(m: i32) = tok) {
      return -m * 2;
    } else {
      return 7;
    }
  }
}

fn RequireNum(tok: Token) -> i32 {
  let .Num(n: i32) = tok else {
    return -11;
  }
  return n + 5;
}

fn MutateNeg(tok: Token, delta: i32) -> i32 {
  var .Neg(m: i32) = tok else {
    return -13;
  }
  m = m * 2 + delta;
  return m;
}

fn NextStep(cur: i32) -> Token {
  if (cur <= 0) {
    return Token.End;
  }
  return Token.Num(cur - (cur % 3) - 1);
}

fn Run() -> i32 {
  var state: i32 = 3141;
  var total: i32 = 0;
  var num_hits: i32 = 0;
  var neg_hits: i32 = 0;

  var i: i32 = 0;
  while (i < 30) {
    state = StepSeed(state);
    let tok: Token = MakeToken(state);
    let a: i32 = EvalIfLet(tok);
    let b: i32 = RequireNum(tok);
    let c: i32 = MutateNeg(tok, i);
    if (b != -11) {
      ++num_hits;
    }
    if (c != -13) {
      ++neg_hits;
    }
    total += a + b + c;
    if (i % 10 == 9) {
      Core.Print(total);
    }
    ++i;
  }
  Core.Print(num_hits);
  Core.Print(neg_hits);

  // while-let: re-evaluates initializer on every iteration until .End or break.
  var cur: i32 = (state % 25) + 12;
  var loop_sum: i32 = 0;
  var iters: i32 = 0;
  while (let .Num(next_val: i32) = NextStep(cur)) {
    cur = next_val;
    loop_sum += next_val;
    ++iters;
    if (next_val == 2) {
      break;
    }
  }
  Core.Print(iters);
  Core.Print(loop_sum);
  Core.Print(cur);
  return 0;
}
