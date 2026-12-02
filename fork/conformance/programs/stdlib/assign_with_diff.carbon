// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: interfaces powering language syntax (operators, conversions)
// EXPECT-EXIT: 0
//
// Differential test for Carbon-native `Core.AssignWith` and `Core.Assign`
// implementations powering simple assignment `=` both directly and through
// checked generics, alongside built-in `i32` assignment in the same file.

import Core library "io";

class Meter {
  var reading: i32;
  var writes: i32;

  fn Make(initial: i32) -> Self {
    return {.reading = initial, .writes = 0};
  }

  impl as Core.AssignWith(i32) {
    fn Op(ref self, other: i32) {
      self.reading = other * 2;
      self.writes = self.writes + 1;
    }
  }

  impl as Core.AssignWith(Self) {
    fn Op(ref self, other: Self) {
      self.reading = other.reading + 5;
      self.writes = self.writes + 10;
    }
  }
}

fn NextStep(ref state: i32) -> i32 {
  state = (state * 53 + 29) % 251;
  return state;
}

fn AssignWithGeneric[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn Run() -> i32 {
  var seed: i32 = 11;
  var m1: Meter = Meter.Make(NextStep(ref seed));
  var m2: Meter = Meter.Make(NextStep(ref seed));

  var i: i32 = 0;
  while (i < 5) {
    let x: i32 = NextStep(ref seed);
    let y: i32 = NextStep(ref seed);

    // Direct `Core.AssignWith(i32)` and `Core.AssignWith(Self)`.
    m1 = x;
    m2 = m1;
    Core.Print(m1.reading);
    Core.Print(m2.reading);

    // Checked generics using `Core.AssignWith(U)` and `Core.Assign`.
    AssignWithGeneric(ref m1, y);
    AssignSame(ref m2, m1);
    Core.Print(m1.reading);
    Core.Print(m2.reading);

    // Plain built-in `i32` assignment in the same file still works.
    var sum: i32 = 0;
    sum = m1.reading + m2.reading;
    Core.Print(sum);

    i = i + 1;
  }

  Core.Print(m1.writes);
  Core.Print(m2.writes);
  return 0;
}
