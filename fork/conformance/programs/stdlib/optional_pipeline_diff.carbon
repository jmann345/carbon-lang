// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
//
// Differential pair: optional_pipeline_diff.diff.cpp is the equivalent C++17
// program. Exercises runtime `Core.Optional(i32)` transformation pipelines,
// implicit `i32 -> Core.Optional(i32)` conversions, ordering/equality on
// runtime Optionals, and `Core.Optional(i32*)` pointer-niche search and
// write-through mutation over a runtime LCG workload.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn CheckedDiv(num: i32, den: i32) -> Core.Optional(i32) {
  if (den == 0) {
    return Core.Optional(i32).None();
  }
  let q: i32 = num / den;
  return q;
}

fn FilterEven(opt: Core.Optional(i32)) -> Core.Optional(i32) {
  if (not opt.HasValue()) {
    return Core.Optional(i32).None();
  }
  let v: i32 = opt.Get();
  if (v % 2 != 0) {
    return Core.Optional(i32).None();
  }
  return Core.Optional(i32).Some(v * 3 + 2);
}

fn ValueOr(opt: Core.Optional(i32), fallback: i32) -> i32 {
  if (opt.HasValue()) {
    return opt.Get();
  }
  return fallback;
}

class Slots {
  var items: array(i32, 10);
}

fn FindFirstAbove(slots: Slots*, threshold: i32) -> Core.Optional(i32*) {
  var i: i32 = 0;
  while (i < 10) {
    if (slots->items[i] > threshold) {
      return Core.Optional(i32*).Some(&slots->items[i]);
    }
    ++i;
  }
  return Core.Optional(i32*).None();
}

fn Run() -> i32 {
  var state: i32 = 5237;
  var prev: Core.Optional(i32) = Core.Optional(i32).None();
  var some_hits: i32 = 0;
  var less_hits: i32 = 0;
  var pipe_acc: i32 = 0;

  var i: i32 = 0;
  while (i < 24) {
    state = StepSeed(state);
    let num: i32 = (state % 199) - 99;
    let den: i32 = (state % 7) - 3;
    let cur: Core.Optional(i32) = FilterEven(CheckedDiv(num, den));
    if (cur.HasValue()) {
      ++some_hits;
    }
    if (prev < cur) {
      ++less_hits;
    }
    pipe_acc += ValueOr(cur, -5);
    prev = cur;
    if (i % 6 == 5) {
      Core.Print(pipe_acc);
      Core.Print(ValueOr(cur, -999));
    }
    ++i;
  }
  Core.Print(some_hits);
  Core.Print(less_hits);
  Core.Print(pipe_acc);

  // Pointer-niche Core.Optional(i32*): find and mutate matching array slots.
  var slots: Slots = {.items = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0)};
  for (k: i32 in Core.Range(10)) {
    state = StepSeed(state);
    slots.items[k] = state % 100;
  }

  var found_count: i32 = 0;
  var step: i32 = 0;
  while (step < 12) {
    state = StepSeed(state);
    let thresh: i32 = (state % 115);
    let hit: Core.Optional(i32*) = FindFirstAbove(&slots, thresh);
    if (hit.HasValue()) {
      ++found_count;
      *hit.Get() = (*hit.Get()) / 2;
    }
    ++step;
  }

  Core.Print(found_count);
  var slot_sum: i32 = 0;
  for (v: i32 in slots.items) {
    slot_sum += v;
  }
  Core.Print(slot_sum);
  return 0;
}
