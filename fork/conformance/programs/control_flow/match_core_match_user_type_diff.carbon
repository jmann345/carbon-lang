// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — sum-type consumption incl. std::variant/std::optional interop
// EXPECT-EXIT: 0
//
// Differential runtime oracle for the `Core.Match` protocol on user-defined
// classes (with both parenless constant and payload alternatives), `const`
// `Core.Optional`, `let ... else`, `while let`, and checked-generic
// `Core.Optional(T)`.

import Core library "io";

choice PairSumView {
  Left(v: i32),
  Right(a: i32, b: i32),
  Empty
}

class PackedSum {
  var tag: i32;
  var first: i32;
  var second: i32;

  fn MakeLeft(v: i32) -> Self {
    return {.tag = 1, .first = v, .second = 0};
  }
  fn MakeRight(a: i32, b: i32) -> Self {
    return {.tag = 2, .first = a, .second = b};
  }
  fn MakeEmpty() -> Self {
    return {.tag = 0, .first = 0, .second = 0};
  }
}

impl PackedSum as Core.Match where .ViewType = PairSumView {
  fn MatchView(self) -> PairSumView {
    if (self.tag == 1) {
      return PairSumView.Left(self.first);
    }
    if (self.tag == 2) {
      return PairSumView.Right(self.first, self.second);
    }
    return PairSumView.Empty;
  }
}

fn EvalSum(s: PackedSum) -> i32 {
  match (s) {
    case .Left(v: i32) => { return v * 10; }
    case .Right(a: i32, b: i32) => { return a + b; }
    case .Empty => { return -5; }
  }
  return -99;
}

fn UnwrapOr[T: Core.Copy & Core.Destroy](o: Core.Optional(T), d: T) -> T {
  let .Some(v: T) = o else { return d; }
  return v;
}

fn ReadConstOpt(o: const Core.Optional(i32)) -> i32 {
  match (o) {
    case .Some(v: i32) => { return v + 1; }
    case .None() => { return 0; }
  }
  return -1;
}

fn DrainOptional(start: i32) -> i32 {
  var cur: Core.Optional(i32) = Core.Optional(i32).Some(start);
  var sum: i32 = 0;
  while (let .Some(v: i32) = cur) {
    sum += v;
    if (v > 1) {
      cur = Core.Optional(i32).Some(v - 1);
    } else {
      cur = Core.Optional(i32).None();
    }
  }
  return sum;
}

fn Run() -> i32 {
  Core.Print(EvalSum(PackedSum.MakeLeft(4)));
  Core.Print(EvalSum(PackedSum.MakeRight(12, 30)));
  Core.Print(EvalSum(PackedSum.MakeEmpty()));

  let some_val: Core.Optional(i32) = Core.Optional(i32).Some(77);
  let none_val: Core.Optional(i32) = Core.Optional(i32).None();
  Core.Print(UnwrapOr(some_val, 0));
  Core.Print(UnwrapOr(none_val, 88));

  let const_some: const Core.Optional(i32) = Core.Optional(i32).Some(25);
  let const_none: const Core.Optional(i32) = Core.Optional(i32).None();
  Core.Print(ReadConstOpt(const_some));
  Core.Print(ReadConstOpt(const_none));

  Core.Print(DrainOptional(5));
  return 0;
}
