// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
//
// Differential pair: checked_generics_diff.diff.cpp is the equivalent C++17
// program. Exercises custom interfaces implemented by both primitive `i32`
// and a user-defined `Core.Copy` class, compound facet constraints, chained
// generic-to-generic calls, and witness dispatch across a runtime LCG loop.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

interface Transform {
  fn Apply(self, k: i32) -> Self;
}

interface Measure {
  fn Score(self) -> i32;
}

impl i32 as Transform {
  fn Apply(self, k: i32) -> Self {
    return (self * 3 + k) % 10007;
  }
}

impl i32 as Measure {
  fn Score(self) -> i32 {
    return self * 2 + 5;
  }
}

class Vec2 {
  var x: i32;
  var y: i32;

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.x = self.x, .y = self.y};
    }
  }
}

impl Vec2 as Transform {
  fn Apply(self, k: i32) -> Self {
    let nx: i32 = (self.x + self.y + k) % 5003;
    let ny: i32 = (self.x * 2 - self.y + k) % 5003;
    return {.x = nx, .y = ny};
  }
}

impl Vec2 as Measure {
  fn Score(self) -> i32 {
    return self.x * 5 - self.y * 3;
  }
}

fn ApplyTwice[T: Core.Copy & Core.Destroy & Transform](
    x: T, a: i32, b: i32) -> T {
  let first: T = x.(Transform.Apply)(a);
  return first.(Transform.Apply)(b);
}

fn PipelineScore[T: Core.Copy & Core.Destroy & Transform & Measure](
    x: T, a: i32, b: i32) -> i32 {
  let evolved: T = ApplyTwice(x, a, b);
  return evolved.(Measure.Score)();
}

fn Run() -> i32 {
  var state: i32 = 5821;
  var num: i32 = 17;
  var vec: Vec2 = {.x = 9, .y = 4};
  var acc_i: i32 = 0;
  var acc_v: i32 = 0;

  var i: i32 = 0;
  while (i < 16) {
    state = StepSeed(state);
    let a: i32 = (state % 43) + 1;
    state = StepSeed(state);
    let b: i32 = (state % 37) + 2;

    num = ApplyTwice(num, a, b);
    let next_vec: Vec2 = ApplyTwice(vec, a, b);
    vec = next_vec;
    let si: i32 = PipelineScore(num, a, b);
    let sv: i32 = PipelineScore(vec, a, b);
    acc_i = (acc_i + si) % 1000003;
    acc_v = (acc_v + sv) % 1000003;

    if (i % 4 == 3) {
      Core.Print(si);
      Core.Print(sv);
    }
    ++i;
  }

  Core.Print(acc_i);
  Core.Print(acc_v);
  Core.Print(vec.x);
  Core.Print(vec.y);
  return 0;
}
