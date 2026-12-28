// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 42
//
// The first guard writes to a different object from its scrutinee.
// The second guard writes through an alias of a const reference. The
// reference must observe the write when the last case runs.

var source: {.bit: bool} = {.bit = true};

fn Reject() -> bool {
  source.bit = false;
  return false;
}

fn Snapshot(s: {.bit: bool}) -> i32 {
  match (s) {
    case {.bit = false} => { return 1; }
    default if (Reject()) => { return 2; }
    case {.bit = true} => { return 12; }
  }
}

fn Borrow(ref s: const {.bit: bool}) -> i32 {
  match (s) {
    case {.bit = false} => { return 3; }
    default if (Reject()) => { return 4; }
    case {.bit = true} => { return 5; }
  }
  return 30;
}

fn Run() -> i32 {
  let a: i32 = Snapshot({.bit = true});
  if (source.bit) { return 6; }
  source.bit = true;
  let b: i32 = Borrow(ref source);
  if (source.bit) { return 7; }
  return a + b;
}
