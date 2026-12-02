// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
//
// Differential pair: generic_class_diff.diff.cpp is the equivalent C++17
// program. Exercises a parameterized generic class with methods and generic
// factory/selection functions instantiated at `i32`, `i64`, `bool`, and a
// user-defined `Core.Copy` class across a runtime LCG loop.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

class Pair(T: Core.Copy & Core.Destroy) {
  fn First(self) -> T {
    return self.first;
  }

  fn Second(self) -> T {
    return self.second;
  }

  fn Swapped(self) -> Self {
    return {.first = self.second, .second = self.first};
  }

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.first = self.first, .second = self.second};
    }
  }

  var first: T;
  var second: T;
}

fn MakePair[T: Core.Copy & Core.Destroy](a: T, b: T) -> Pair(T) {
  return {.first = a, .second = b};
}

fn Select[T: Core.Copy & Core.Destroy](cond: bool, a: T, b: T) -> T {
  if (cond) {
    return a;
  }
  return b;
}

class Tag {
  var id: i32;
  var weight: i32;

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.id = self.id, .weight = self.weight};
    }
  }
}

fn Run() -> i32 {
  var state: i32 = 8191;
  var sum_i32: i32 = 0;
  var sum_i64: i64 = 0;
  var true_count: i32 = 0;
  var tag_sum: i32 = 0;

  var i: i32 = 0;
  while (i < 16) {
    state = StepSeed(state);
    let a: i32 = state % 251;
    state = StepSeed(state);
    let b: i32 = state % 241;

    let pi: Pair(i32) = MakePair(a, b);
    let pi_swapped: Pair(i32) = pi.Swapped();
    let ordered_i: Pair(i32) = Select(a > b, pi_swapped, pi);
    let chosen_i: i32 = Select(i % 2 == 0, ordered_i.First(), ordered_i.Second());
    sum_i32 += chosen_i;

    let big_a: i64 = (a as i64) * 100000 + (i as i64);
    let big_b: i64 = (b as i64) * 100000 + 7;
    let pl: Pair(i64) = MakePair(big_a, big_b);
    let swapped_l: Pair(i64) = pl.Swapped();
    sum_i64 += Select(a % 3 == 0, swapped_l.First(), swapped_l.Second());

    let pb: Pair(bool) = MakePair(a % 2 == 0, b % 2 == 1);
    let pb_swapped: Pair(bool) = pb.Swapped();
    if (Select(i % 3 == 0, pb.First(), pb_swapped.First())) {
      ++true_count;
    }

    let t1: Tag = {.id = a, .weight = i + 1};
    let t2: Tag = {.id = b, .weight = i + 3};
    let pt: Pair(Tag) = MakePair(t1, t2);
    let pt_swapped: Pair(Tag) = pt.Swapped();
    let picked: Tag = Select(a < b, pt.First(), pt_swapped.First());
    tag_sum += picked.id * picked.weight;

    if (i % 4 == 3) {
      Core.Print(sum_i32);
      Core.Print((sum_i64 % 1000003) as i32);
    }
    ++i;
  }

  Core.Print(sum_i32);
  Core.Print((sum_i64 % 1000003) as i32);
  Core.Print(true_count);
  Core.Print(tag_sum);
  return 0;
}
