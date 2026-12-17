// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/import_member_then_set.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/import_member_then_set.carbon

// An importing file reaches a member of an imported `overload fn` set both
// through the body of an imported generic and through the set's name, in
// either order. Each member keeps its `:overload<N>` symbol whichever is
// imported first.

// --- lib.carbon

library "[[@TEST_NAME]]";

overload fn P(unused x: i32) -> i32 { return 1; }
overload fn P(unused b: bool) -> i32 { return 2; }

fn Gen[T: Core.ImplicitAs(i32)](x: T) -> i32 { return P(x); }

// --- member_first.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn UseGen() -> i32 { return Gen(7 as i16); }
fn UseSet() -> i32 { return P(true); }

// --- set_first.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn UseSet() -> i32 { return P(true); }
fn UseGen() -> i32 { return Gen(7 as i16); }
