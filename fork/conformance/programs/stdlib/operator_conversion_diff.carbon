// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: interfaces powering language syntax (operators, conversions)
// EXPECT-EXIT: 0
//
// Differential pair: operator_conversion_diff.diff.cpp is the equivalent C++17
// program. Exercises Core syntax interfaces (`Core.Copy`, `Core.ImplicitAs`,
// `Core.As`, `Core.EqWith`, `Core.OrderedWith`, `Core.AddWith`, and
// `Core.IndexWith`) over runtime LCG inputs.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

class Score {
  var raw: i32;

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.raw = self.raw};
    }
  }
}

class Scaled {
  var value: i32;
}

impl i32 as Core.ImplicitAs(Score) {
  fn Convert(self: i32) -> Score {
    return {.raw = self};
  }
}

impl Score as Core.As(Scaled) {
  fn Convert(self: Score) -> Scaled {
    return {.value = self.raw * 3 + 5};
  }
}

impl Score as Core.EqWith(Score) {
  fn Equal(self, other: Score) -> bool {
    return self.raw == other.raw;
  }
  fn NotEqual(self, other: Score) -> bool {
    return self.raw != other.raw;
  }
}

impl Score as Core.OrderedWith(Score) {
  fn Less(self, other: Score) -> bool {
    return self.raw < other.raw;
  }
  fn LessOrEquivalent(self, other: Score) -> bool {
    return self.raw <= other.raw;
  }
  fn Greater(self, other: Score) -> bool {
    return self.raw > other.raw;
  }
  fn GreaterOrEquivalent(self, other: Score) -> bool {
    return self.raw >= other.raw;
  }
}

impl Score as Core.AddWith(Score) where .Result = Score {
  fn Op(self, other: Score) -> Score {
    return {.raw = self.raw + other.raw};
  }
}

class Ring4 {
  fn Make(a: i32, b: i32, c: i32, d: i32) -> Ring4 {
    return {.data = (a, b, c, d)};
  }

  var data: array(i32, 4);
}

impl Ring4 as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, subscript: i32) -> i32 {
    return self.data[subscript % 4];
  }
}

fn AcceptScore(s: Score) -> i32 {
  let sc: Scaled = s as Scaled;
  return sc.value;
}

fn BoolBit(b: bool) -> i32 {
  return if b then 1 else 0;
}

fn Run() -> i32 {
  var state: i32 = 3571;
  var cmp_acc: i32 = 0;
  var sum_acc: i32 = 0;

  var i: i32 = 0;
  while (i < 16) {
    state = StepSeed(state);
    let x: i32 = (state % 41) - 20;
    state = StepSeed(state);
    let y: i32 = (state % 41) - 20;

    // Implicit i32 -> Score conversion on initializer and argument.
    let sa: Score = x;
    let sb: Score = y;
    let combined: Score = sa + sb;
    let scaled: Scaled = combined as Scaled;
    let via_implicit: i32 = AcceptScore(x + y);

    let mask: i32 = BoolBit(sa == sb) + BoolBit(sa != sb) * 2 +
        BoolBit(sa < sb) * 4 + BoolBit(sa <= sb) * 8 +
        BoolBit(sa > sb) * 16 + BoolBit(sa >= sb) * 32;
    cmp_acc += mask * (i + 1);
    sum_acc += scaled.value + via_implicit;

    if (i % 4 == 3) {
      Core.Print(mask);
      Core.Print(scaled.value);
    }
    ++i;
  }

  let ring: Ring4 = Ring4.Make(state % 19, (state / 3) % 23, (state / 5) % 29,
                               (state / 7) % 31);
  var ring_acc: i32 = 0;
  var idx: i32 = 0;
  while (idx < 14) {
    ring_acc += ring[idx] * (idx + 1);
    ++idx;
  }

  Core.Print(cmp_acc);
  Core.Print(sum_acc);
  Core.Print(ring_acc);
  return 0;
}
