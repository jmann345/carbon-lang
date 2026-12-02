// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for control_flow/if_let_let_else_diff.carbon.

#include <cstdio>
#include <variant>

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct Num {
  int v;
};
struct Neg {
  int v;
};
struct End {};
using Token = std::variant<Num, Neg, End>;

static auto MakeToken(int seed) -> Token {
  int tag = seed % 5;
  int mag = (seed % 73) + 1;
  if (tag == 0 || tag == 1) {
    return Num{mag};
  } else if (tag == 2 || tag == 3) {
    return Neg{mag};
  }
  return End{};
}

static auto EvalIfLet(Token tok) -> int {
  if (auto* n = std::get_if<Num>(&tok)) {
    return n->v * 3 + 1;
  } else {
    if (auto* m = std::get_if<Neg>(&tok)) {
      return -m->v * 2;
    } else {
      return 7;
    }
  }
}

static auto RequireNum(Token tok) -> int {
  auto* n = std::get_if<Num>(&tok);
  if (!n) {
    return -11;
  }
  return n->v + 5;
}

static auto MutateNeg(Token tok, int delta) -> int {
  auto* m_ptr = std::get_if<Neg>(&tok);
  if (!m_ptr) {
    return -13;
  }
  int m = m_ptr->v;
  m = m * 2 + delta;
  return m;
}

static auto NextStep(int cur) -> Token {
  if (cur <= 0) {
    return End{};
  }
  return Num{cur - (cur % 3) - 1};
}

auto main() -> int {
  int state = 3141;
  int total = 0;
  int num_hits = 0;
  int neg_hits = 0;

  for (int i = 0; i < 30; ++i) {
    state = StepSeed(state);
    Token tok = MakeToken(state);
    int a = EvalIfLet(tok);
    int b = RequireNum(tok);
    int c = MutateNeg(tok, i);
    if (b != -11) {
      ++num_hits;
    }
    if (c != -13) {
      ++neg_hits;
    }
    total += a + b + c;
    if (i % 10 == 9) {
      std::printf("%d\n", total);
    }
  }
  std::printf("%d\n", num_hits);
  std::printf("%d\n", neg_hits);

  int cur = (state % 25) + 12;
  int loop_sum = 0;
  int iters = 0;
  while (true) {
    Token next_tok = NextStep(cur);
    auto* p = std::get_if<Num>(&next_tok);
    if (!p) {
      break;
    }
    int next_val = p->v;
    cur = next_val;
    loop_sum += next_val;
    ++iters;
    if (next_val == 2) {
      break;
    }
  }
  std::printf("%d\n", iters);
  std::printf("%d\n", loop_sum);
  std::printf("%d\n", cur);
  return 0;
}
