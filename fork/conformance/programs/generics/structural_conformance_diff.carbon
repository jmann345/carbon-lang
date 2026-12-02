// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Template-style structural conformance to nominal constraints
// EXPECT-EXIT: 0
//
// Differential pair: structural_conformance_diff.diff.cpp is the equivalent
// C++17 program using SFINAE trait dispatch. Exercises multi-method `template
// constraint` structural satisfaction without `impl` declarations, overload
// fallback for non-conforming types, and a checked generic caller forwarding
// to a template-constrained helper across a runtime LCG loop.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

template constraint Metric {
  fn Weight(self) -> i32;
  fn Bias(self) -> i32;
}

class LinearBox {
  var w: i32;
  var b: i32;

  fn Weight(self) -> i32 {
    return self.w;
  }

  fn Bias(self) -> i32 {
    return self.b;
  }
}

class ScaledBox {
  var k: i32;

  fn Weight(self) -> i32 {
    return self.k * 2 + 1;
  }

  fn Bias(self) -> i32 {
    return self.k % 11;
  }
}

class PartialBox {
  // Missing `Bias`: must NOT satisfy `Metric`.
  var w: i32;

  fn Weight(self) -> i32 {
    return self.w;
  }
}

overload fn EvalMetric[template T: Metric](x: T, scale: i32) -> i32 {
  return x.Weight() * scale + x.Bias();
}
overload fn EvalMetric[template T: type](unused x: T, scale: i32) -> i32 {
  return -(scale * 3 + 5);
}

fn DirectMetric[template T: Metric](x: T, scale: i32) -> i32 {
  return x.Weight() * scale - x.Bias();
}

fn CheckedForward[U: type](x: U, scale: i32) -> i32 {
  return DirectMetric(x, scale);
}

fn Run() -> i32 {
  var state: i32 = 6151;
  var acc_eval: i32 = 0;
  var acc_fwd: i32 = 0;

  var i: i32 = 0;
  while (i < 16) {
    state = StepSeed(state);
    let w: i32 = (state % 29) + 1;
    let b: i32 = state % 17;
    let scale: i32 = (i % 5) + 1;

    let lb: LinearBox = {.w = w, .b = b};
    let sb: ScaledBox = {.k = w + b};
    let pb: PartialBox = {.w = w};

    let e1: i32 = EvalMetric(lb, scale);
    let e2: i32 = EvalMetric(sb, scale);
    let e3: i32 = EvalMetric(pb, scale);
    acc_eval += e1 + e2 + e3;

    let f1: i32 = CheckedForward(lb, scale);
    let f2: i32 = CheckedForward(sb, scale);
    acc_fwd += f1 + f2;

    if (i % 4 == 3) {
      Core.Print(e1);
      Core.Print(e2);
      Core.Print(e3);
    }
    ++i;
  }

  Core.Print(acc_eval);
  Core.Print(acc_fwd);
  return 0;
}
