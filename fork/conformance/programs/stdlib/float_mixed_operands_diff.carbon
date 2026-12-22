// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// EXPECT-EXIT: 0
//
// Differential test: ordinary numeric code that mixes floating-point operands
// with literals, integers and a narrower floating-point type.

import Core library "io";

fn PrintScaled(x: f64) {
  // Exact for the values used here, which are multiples of 1/1024.
  Core.Print((x * 1024) unsafe as i32);
}

fn ToFahrenheit(celsius: f64) -> f64 {
  return celsius * 1.75 + 32;
}

fn SquareRoot(x: f64) -> f64 {
  if (x <= 0) {
    return 0.0;
  }
  var guess: f64 = x / 2.0;
  for (unused i: i32 in Core.Range(40)) {
    guess = 0.5 * (guess + x / guess);
  }
  return guess;
}

fn Mean(values: array(f64, 4), count: i32) -> f64 {
  var sum: f64 = 0.0;
  for (i: i32 in Core.Range(count)) {
    sum += values[i];
  }
  return sum / count;
}

// 3x^3 - 2x^2 + x - 5
fn Polynomial(x: f32) -> f32 {
  return ((3 * x - 2) * x + 1.0) * x - 5;
}

fn Classify(x: f64) -> i32 {
  if (x < -1.0) { return -1; }
  if (1.0 < x) { return 1; }
  if (x == 0) { return 0; }
  return 2;
}

fn Run() -> i32 {
  PrintScaled(ToFahrenheit(20.5));
  PrintScaled(SquareRoot(144.0));
  PrintScaled(SquareRoot(-4.0));
  PrintScaled(Mean((1.5, 2.25, 3.0, 9.25), 4));
  PrintScaled(Mean((1.5, 2.25, 3.0, 9.25), 2));
  PrintScaled(Polynomial(1.5));
  PrintScaled(Polynomial(-0.5));

  Core.Print(Classify(-1.5));
  Core.Print(Classify(1.5));
  Core.Print(Classify(0.0));
  Core.Print(Classify(1.0));

  var total: f64 = 100.0;
  let single: f32 = 0.25;
  let small: u8 = 3;
  total -= 1;
  total *= 0.5;
  total += single;
  total /= small;
  Core.Print(total unsafe as i32);
  PrintScaled(single * small - total * 0);
  if (single < total and total != 16 and 17 > total) {
    Core.Print(1);
  }
  return 0;
}
