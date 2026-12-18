// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_var_alternative_usefulness.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_var_alternative_usefulness.carbon

// Usefulness and dead-`default` checks for a `var`-wrapped alternative arm,
// which keys through the alternative's payload root, on a choice declared in
// another library.

// --- opt.carbon
library "opt";

choice OptInt {
  Some(x: i32),
  None
}

// --- fail_var_after_payload_binding.carbon
library "[[@TEST_NAME]]";

import library "opt";

fn F(o: OptInt) -> i32 {
  match (o) {
    case .Some(m: i32) => { return m; }
    case var .Some(n: i32) => { n = n + 1; return n; }
    case .None => { return 0; }
  }
  return -1;
}

// --- fail_constant_after_var.carbon
library "[[@TEST_NAME]]";

import library "opt";

fn F(o: OptInt) -> i32 {
  match (o) {
    case var .Some(n: i32) => { n = n + 1; return n; }
    case .Some(5) => { return 5; }
    case .None => { return 0; }
  }
  return -1;
}

// --- fail_default_after_var_union.carbon
library "[[@TEST_NAME]]";

import library "opt";

fn F(o: OptInt) -> i32 {
  match (o) {
    case var .Some(n: i32) => { n = n + 1; return n; }
    case .None => { return 0; }
    default => { return -1; }
  }
  return -2;
}

// --- fail_guarded_default_after_var_union.carbon
library "[[@TEST_NAME]]";

import library "opt";

fn F(o: OptInt, g: bool) -> i32 {
  match (o) {
    case .None => { return 0; }
    case var .Some(n: i32) => { n = n + 1; return n; }
    default if (g) => { return -1; }
  }
  return -2;
}

// --- fail_guarded_var_after_payload_binding.carbon
library "[[@TEST_NAME]]";

import library "opt";

fn F(o: OptInt, g: bool) -> i32 {
  match (o) {
    case .Some(m: i32) => { return m; }
    case var .Some(n: i32) if (g) => { n = n + 1; return n; }
    case .None => { return 0; }
  }
  return -1;
}

// --- guarded_var_covers_nothing.carbon
library "[[@TEST_NAME]]";

import library "opt";

fn F(o: OptInt, g: bool) -> i32 {
  match (o) {
    case var .Some(n: i32) if (g) => { n = n + 1; return n; }
    case .Some(m: i32) => { return m; }
    case .None => { return 0; }
  }
  return -1;
}
