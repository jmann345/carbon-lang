// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
//
// Differential pair: loops_diff.diff.cpp is the equivalent C++17 program.
// Exercises nested `while` loops with `break`/`continue`, Collatz trajectories
// over runtime LCG seeds, runtime-bounded `Core.Range` and
// `Core.InclusiveRange`, and range-based `for` over a runtime-filled array.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn CollatzDigest(start: i32) -> i32 {
  var n: i32 = start;
  var steps: i32 = 0;
  var peak: i32 = n;
  while (n > 1) {
    ++steps;
    if (steps > 80) {
      break;
    }
    if (n % 2 == 0) {
      n = n / 2;
      continue;
    }
    n = n * 3 + 1;
    if (n > peak) {
      peak = n;
    }
  }
  return steps * 1000 + (peak % 997);
}

fn Run() -> i32 {
  var state: i32 = 7717;
  var collatz_sum: i32 = 0;

  var i: i32 = 0;
  while (i < 12) {
    state = StepSeed(state);
    let seed_val: i32 = (state % 90) + 5;
    let d: i32 = CollatzDigest(seed_val);
    collatz_sum += d;
    if (i % 4 == 3) {
      Core.Print(d);
    }
    ++i;
  }
  Core.Print(collatz_sum);

  // Nested while loops with inner break and continue.
  var grid_acc: i32 = 0;
  var row: i32 = 0;
  while (row < 10) {
    var col: i32 = 0;
    while (col < 10) {
      ++col;
      if ((row + col) % 3 == 0) {
        continue;
      }
      if (row * col > 32) {
        break;
      }
      grid_acc += row * 7 + col;
    }
    ++row;
  }
  Core.Print(grid_acc);

  // Runtime-bounded Core.Range and Core.InclusiveRange.
  state = StepSeed(state);
  let limit: i32 = (state % 15) + 8;
  var range_acc: i32 = 0;
  for (k: i32 in Core.Range(limit)) {
    range_acc += k * k;
  }
  Core.Print(range_acc);

  let lo: i32 = (state % 7) + 2;
  let hi: i32 = lo + (state % 9) + 3;
  var inc_acc: i32 = 0;
  for (k: i32 in Core.InclusiveRange(lo, hi)) {
    if (k % 2 == 0) {
      inc_acc += k * 3;
    } else {
      inc_acc += k;
    }
  }
  Core.Print(inc_acc);

  // Runtime-populated array iterated with range-based for.
  var table: array(i32, 12) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
  for (idx: i32 in Core.Range(12)) {
    state = StepSeed(state);
    table[idx] = (state % 101) - 50;
  }
  var arr_hash: i32 = 17;
  for (v: i32 in table) {
    arr_hash = (arr_hash * 31 + v) % 1000003;
  }
  Core.Print(arr_hash);
  return 0;
}
