// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   1
//   0
//   10
//   42
//   5
//   6
//   40

import Core library "io";

choice Flag {
  Bit(b: bool),
  Missing
}

// The unguarded arms cover both payload values and the other alternative.
// The nested match returns on every path, including the binding arm.
fn Score(f: Flag, n: i32) -> i32 {
  match (f) {
    case .Bit(true) if (n < 0) => { return -1; }
    case .Bit(true) => { return 1; }
    case .Bit(false) => { return 0; }
    case .Missing => {
      match (n) {
        case 0 => { return 10; }
        case k: i32 => { return k; }
      }
    }
  }
}

// A real arm can still reach the statement following an exhaustive match.
fn Resume(b: bool) -> i32 {
  match (b) {
    case false => {}
    case true => { return 6; }
  }
  return 5;
}

fn Reject(ref bit: bool) -> bool {
  bit = false;
  return false;
}

// The guard changes the value after the false case has been tested.
fn ChangedDuringMatch() -> i32 {
  var bit: bool = true;
  match (bit) {
    case false => { return 10; }
    case ref r: bool if (Reject(ref r)) => { return 20; }
    case true => { return 30; }
  }
  return 40;
}

fn Run() -> i32 {
  Core.Print(Score(Flag.Bit(true), -2));
  Core.Print(Score(Flag.Bit(true), 2));
  Core.Print(Score(Flag.Bit(false), -2));
  Core.Print(Score(Flag.Missing, 0));
  Core.Print(Score(Flag.Missing, 42));
  Core.Print(Resume(false));
  Core.Print(Resume(true));
  Core.Print(ChangedDuringMatch());
  return 0;
}
