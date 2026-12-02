// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
//
// Differential pair: classes_diff.diff.cpp is the equivalent C++17 program.
// Exercises user-defined classes with static factories, mutating `ref self`
// methods, read-only value `self` methods, explicit `Core.Copy` independence,
// and class composition driven by a runtime LCG sequence.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

class Counter {
  fn Make(init: i32, step: i32) -> Counter {
    return {.value = init, .step = step, .ops = 0};
  }

  fn Advance(ref self, delta: i32) {
    self.value = (self.value + delta * self.step) % 100003;
    ++self.ops;
  }

  fn ScaleStep(ref self, mult: i32) {
    let next_step: i32 = (self.step * mult + 1) % 29;
    self.step = if next_step == 0 then 1 else next_step;
  }

  fn Digest(self) -> i32 {
    return self.value * 7 + self.step * 13 + self.ops * 31;
  }

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.value = self.value, .step = self.step, .ops = self.ops};
    }
  }

  var value: i32;
  var step: i32;
  var ops: i32;
}

class DualTracker {
  fn Make(seed: i32) -> DualTracker {
    let a: Counter = Counter.Make(seed % 97, (seed % 7) + 1);
    let b: Counter = Counter.Make((seed / 3) % 89, (seed % 5) + 2);
    return {.lo = a, .hi = b};
  }

  fn Feed(ref self, x: i32) {
    if (x % 2 == 0) {
      self.lo.Advance(x % 41);
      if (x % 6 == 0) {
        self.lo.ScaleStep(3);
      }
    } else {
      self.hi.Advance((x % 37) + 1);
      if (x % 5 == 0) {
        self.hi.ScaleStep(2);
      }
    }
  }

  fn Checksum(self) -> i32 {
    return self.lo.Digest() - self.hi.Digest();
  }

  var lo: Counter;
  var hi: Counter;
}

fn MutateCopy(c: Counter, extra: i32) -> i32 {
  var local: Counter = c;
  local.Advance(extra);
  local.ScaleStep(5);
  return local.Digest();
}

fn Run() -> i32 {
  var state: i32 = 4219;
  var tracker: DualTracker = DualTracker.Make(state);

  var i: i32 = 0;
  while (i < 24) {
    state = StepSeed(state);
    tracker.Feed(state);
    if (i % 6 == 5) {
      Core.Print(tracker.Checksum());
    }
    ++i;
  }

  // Copy independence: mutating a Core.Copy snapshot must not affect tracker.
  var snap: Counter = tracker.lo;
  snap.Advance(19);
  Core.Print(snap.Digest());
  Core.Print(tracker.lo.Digest());
  Core.Print(MutateCopy(tracker.hi, 11));
  Core.Print(tracker.hi.Digest());
  Core.Print(tracker.lo.ops);
  Core.Print(tracker.hi.ops);
  return 0;
}
