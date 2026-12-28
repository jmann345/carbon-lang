// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: COMPILE-FAIL the coverage analysis gives up on a large set of overlapping arms and reports an exhaustive match as nonexhaustive
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   15
//   21
//
// These 85 overlapping arms over a tuple of 14 `bool` values cover every one of
// its 16384 values (checked by brute force when the program was written), and no
// arm is covered by the arms before it, so the `match` is exhaustive without a
// `default` arm (docs/design/pattern_matching.md, "Refutability, overlap,
// usefulness, and exhaustiveness").

import Core library "io";

fn F(t: (bool, bool, bool, bool, bool, bool, bool, bool, bool, bool, bool, bool, bool, bool)) -> i32 {
  match (t) {
    case (false, _: bool, false, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, true, false, _: bool) => { return 0; }
    case (_: bool, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, false, false, true, _: bool, _: bool, true) => { return 1; }
    case (false, false, _: bool, true, true, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, true, _: bool) => { return 2; }
    case (_: bool, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, false, false, _: bool, true, _: bool, _: bool) => { return 3; }
    case (false, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, false, _: bool) => { return 4; }
    case (_: bool, _: bool, _: bool, _: bool, true, false, false, _: bool, _: bool, true, false, _: bool, false, _: bool) => { return 5; }
    case (_: bool, true, _: bool, _: bool, _: bool, _: bool, false, _: bool, true, _: bool, _: bool, _: bool, true, true) => { return 6; }
    case (_: bool, _: bool, _: bool, true, true, _: bool, _: bool, _: bool, _: bool, _: bool, true, false, _: bool, _: bool) => { return 7; }
    case (_: bool, _: bool, true, _: bool, _: bool, false, true, _: bool, _: bool, true, false, _: bool, _: bool, _: bool) => { return 8; }
    case (true, _: bool, false, true, _: bool, _: bool, _: bool, false, _: bool, true, _: bool, _: bool, _: bool, _: bool) => { return 9; }
    case (false, true, _: bool, _: bool, _: bool, _: bool, true, false, false, _: bool, false, _: bool, _: bool, _: bool) => { return 10; }
    case (_: bool, _: bool, true, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, false) => { return 11; }
    case (false, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, false, _: bool) => { return 12; }
    case (_: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, false, true, false, _: bool, _: bool, _: bool, true) => { return 13; }
    case (_: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, _: bool, false, _: bool, _: bool, false, false, _: bool) => { return 14; }
    case (_: bool, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, true, _: bool, _: bool) => { return 15; }
    case (false, _: bool, _: bool, true, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool) => { return 16; }
    case (_: bool, true, true, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, false, false, _: bool, _: bool) => { return 17; }
    case (true, _: bool, false, _: bool, true, _: bool, _: bool, _: bool, false, _: bool, true, _: bool, false, _: bool) => { return 18; }
    case (_: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, true, true, false, true) => { return 19; }
    case (true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, false, false) => { return 20; }
    case (_: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, true, _: bool, true, false) => { return 21; }
    case (true, false, false, false, _: bool, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 22; }
    case (_: bool, _: bool, false, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, true, true, _: bool) => { return 23; }
    case (_: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, false, _: bool, false, _: bool, false) => { return 24; }
    case (_: bool, false, false, _: bool, _: bool, true, _: bool, _: bool, _: bool, false, _: bool, false, _: bool, true) => { return 25; }
    case (_: bool, _: bool, _: bool, _: bool, false, false, true, _: bool, _: bool, _: bool, false, false, _: bool, true) => { return 26; }
    case (true, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, false, _: bool, true, false, _: bool, _: bool) => { return 27; }
    case (true, true, _: bool, _: bool, false, true, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool) => { return 28; }
    case (false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, true, true, _: bool) => { return 29; }
    case (true, true, _: bool, _: bool, _: bool, _: bool, false, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 30; }
    case (_: bool, true, _: bool, _: bool, _: bool, _: bool, false, true, false, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 31; }
    case (false, _: bool, _: bool, _: bool, _: bool, true, _: bool, false, _: bool, _: bool, _: bool, _: bool, false, _: bool) => { return 32; }
    case (_: bool, _: bool, _: bool, true, _: bool, true, _: bool, false, _: bool, _: bool, _: bool, false, _: bool, true) => { return 33; }
    case (false, _: bool, _: bool, true, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false) => { return 34; }
    case (false, true, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, true, false, true, _: bool) => { return 35; }
    case (false, _: bool, false, false, _: bool, _: bool, _: bool, true, _: bool, _: bool, true, _: bool, _: bool, _: bool) => { return 36; }
    case (true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, true, _: bool, _: bool, _: bool, _: bool, true) => { return 37; }
    case (true, _: bool, false, true, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, false, true, _: bool) => { return 38; }
    case (true, false, _: bool, _: bool, _: bool, false, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 39; }
    case (_: bool, _: bool, _: bool, true, _: bool, _: bool, _: bool, false, _: bool, _: bool, false, true, _: bool, _: bool) => { return 40; }
    case (_: bool, true, _: bool, false, _: bool, _: bool, true, _: bool, _: bool, _: bool, true, true, _: bool, _: bool) => { return 41; }
    case (_: bool, true, _: bool, _: bool, true, _: bool, false, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool) => { return 42; }
    case (_: bool, false, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, true, _: bool) => { return 43; }
    case (true, _: bool, true, _: bool, true, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 44; }
    case (_: bool, false, true, _: bool, false, _: bool, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 45; }
    case (_: bool, false, false, true, _: bool, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, true) => { return 46; }
    case (true, _: bool, false, _: bool, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, true, _: bool, false) => { return 47; }
    case (_: bool, _: bool, _: bool, _: bool, _: bool, true, false, false, true, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 48; }
    case (_: bool, false, true, true, false, _: bool, _: bool, _: bool, true, true, _: bool, _: bool, _: bool, _: bool) => { return 49; }
    case (_: bool, _: bool, false, true, true, _: bool, _: bool, true, _: bool, _: bool, false, _: bool, _: bool, _: bool) => { return 50; }
    case (true, _: bool, false, _: bool, _: bool, true, _: bool, _: bool, true, _: bool, false, _: bool, true, _: bool) => { return 51; }
    case (_: bool, true, false, _: bool, _: bool, false, _: bool, _: bool, _: bool, false, _: bool, false, _: bool, _: bool) => { return 52; }
    case (_: bool, _: bool, true, _: bool, _: bool, false, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, false) => { return 53; }
    case (false, false, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, _: bool) => { return 54; }
    case (_: bool, false, _: bool, false, false, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, false) => { return 55; }
    case (_: bool, _: bool, true, false, _: bool, _: bool, _: bool, false, _: bool, true, _: bool, false, _: bool, _: bool) => { return 56; }
    case (_: bool, _: bool, true, _: bool, true, _: bool, true, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool) => { return 57; }
    case (_: bool, false, _: bool, _: bool, _: bool, false, _: bool, _: bool, false, _: bool, true, _: bool, _: bool, _: bool) => { return 58; }
    case (true, _: bool, _: bool, _: bool, true, _: bool, false, _: bool, _: bool, _: bool, _: bool, true, true, true) => { return 59; }
    case (_: bool, true, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, true) => { return 60; }
    case (_: bool, _: bool, _: bool, false, _: bool, false, _: bool, _: bool, true, false, true, _: bool, _: bool, _: bool) => { return 61; }
    case (true, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, false) => { return 62; }
    case (true, true, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool) => { return 63; }
    case (_: bool, false, true, false, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 64; }
    case (false, _: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, true, _: bool) => { return 65; }
    case (_: bool, _: bool, true, _: bool, _: bool, _: bool, _: bool, true, true, _: bool, _: bool, _: bool, false, _: bool) => { return 66; }
    case (true, _: bool, _: bool, _: bool, _: bool, _: bool, true, true, _: bool, _: bool, _: bool, _: bool, _: bool, true) => { return 67; }
    case (_: bool, _: bool, true, _: bool, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool) => { return 68; }
    case (_: bool, true, _: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, _: bool, false, true, _: bool, false) => { return 69; }
    case (_: bool, true, _: bool, true, _: bool, true, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, _: bool) => { return 70; }
    case (false, _: bool, _: bool, _: bool, false, false, _: bool, _: bool, true, _: bool, _: bool, _: bool, false, _: bool) => { return 71; }
    case (_: bool, _: bool, _: bool, _: bool, true, false, _: bool, _: bool, _: bool, _: bool, false, false, true, _: bool) => { return 72; }
    case (true, _: bool, _: bool, false, _: bool, true, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 73; }
    case (false, _: bool, _: bool, _: bool, true, _: bool, _: bool, true, false, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 74; }
    case (_: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, false, _: bool, true, _: bool, _: bool, _: bool, true) => { return 75; }
    case (false, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, true, _: bool, false, _: bool, _: bool, _: bool) => { return 76; }
    case (false, _: bool, _: bool, _: bool, _: bool, false, _: bool, _: bool, _: bool, _: bool, true, _: bool, false, false) => { return 77; }
    case (_: bool, true, _: bool, _: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, false, false, true, _: bool) => { return 78; }
    case (_: bool, _: bool, false, _: bool, false, _: bool, _: bool, false, _: bool, _: bool, true, true, _: bool, _: bool) => { return 79; }
    case (_: bool, false, _: bool, _: bool, false, _: bool, false, _: bool, _: bool, _: bool, false, _: bool, _: bool, true) => { return 80; }
    case (_: bool, _: bool, true, true, _: bool, _: bool, _: bool, _: bool, true, false, _: bool, _: bool, true, _: bool) => { return 81; }
    case (_: bool, _: bool, _: bool, _: bool, true, _: bool, _: bool, false, false, true, false, false, _: bool, _: bool) => { return 82; }
    case (_: bool, true, _: bool, _: bool, false, _: bool, false, _: bool, false, _: bool, _: bool, _: bool, _: bool, _: bool) => { return 83; }
    case (_: bool, _: bool, _: bool, true, true, _: bool, true, _: bool, _: bool, true, _: bool, _: bool, true, _: bool) => { return 84; }
  }
  return -1;
}

fn Run() -> i32 {
  Core.Print(F((false, false, false, false, false, false, false, false, false, false, false, false, false, false)));
  Core.Print(F((true, true, true, true, true, true, true, true, true, true, true, true, true, true)));
  Core.Print(F((true, false, true, false, true, false, true, false, true, false, true, false, true, false)));
  return 0;
}
