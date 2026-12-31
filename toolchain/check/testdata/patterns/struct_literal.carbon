// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/patterns/struct_literal.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/patterns/struct_literal.carbon

// Each field of a struct literal matches the part of the pattern with its name.

// --- fail_error_in_field_of_argument.carbon

library "[[@TEST_NAME]]";

fn F({.a = unused a: i32, .b = unused b: i32}) {}
fn Nested({.a = (unused a: i32, unused b: i32), .c = unused ref c: i32}) {}

fn Call(ref r: i32) {
  // CHECK:STDERR:        ╭─┤ fail_error_in_field_of_argument.carbon:[[@LINE+6]]:11
  // CHECK:STDERR: ->     │   F({.a = missing_a, .b = 2});
  // CHECK:STDERR:        ·           ━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: name `missing_a` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F({.a = missing_a, .b = 2});
  // CHECK:STDERR:        ╭─┤ fail_error_in_field_of_argument.carbon:[[@LINE+6]]:19
  // CHECK:STDERR: ->     │   F({.b = 2, .a = missing_b});
  // CHECK:STDERR:        ·                   ━━━━┳━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ error: name `missing_b` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F({.b = 2, .a = missing_b});
  // CHECK:STDERR:        ╭─┤ fail_error_in_field_of_argument.carbon:[[@LINE+6]]:20
  // CHECK:STDERR: ->     │   Nested({.a = (1, missing_c), .c = ref r});
  // CHECK:STDERR:        ·                    ━━━━┳━━━━
  // CHECK:STDERR:        ·                        ┗━━┫ error: name `missing_c` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Nested({.a = (1, missing_c), .c = ref r});
}

// --- fail_error_in_field_of_let.carbon

library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_error_in_field_of_let.carbon:[[@LINE+9]]:60
  // CHECK:STDERR: ->     │   let {.a = unused a: i32, .b = var unused b: i32} = {.a = missing, .b = 2};
  // CHECK:STDERR:        ·                                                            ┳━━━━━━
  // CHECK:STDERR:        ·                                                            ┗━━┫ error: name
  // CHECK:STDERR:        ·                                                               ┃        `missing`
  // CHECK:STDERR:        ·                                                               ┃        not found
  // CHECK:STDERR:        ·                                                               ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let {.a = unused a: i32, .b = var unused b: i32} = {.a = missing, .b = 2};
}

// --- fail_error_in_field_of_pattern.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_error_in_field_of_pattern.carbon:[[@LINE+6]]:22
// CHECK:STDERR: ->     │ fn F({.a = unused a: Undefined, .b = unused b: i32}) {}
// CHECK:STDERR:        ·                      ━━━━┳━━━━
// CHECK:STDERR:        ·                          ┗━━┫ error: name `Undefined` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F({.a = unused a: Undefined, .b = unused b: i32}) {}

fn Call() {
  F({.a = 1, .b = 2});
}

// --- fail_error_in_specific.carbon

library "[[@TEST_NAME]]";

class NoX {}
// CHECK:STDERR:        ╭─┤ fail_error_in_specific.carbon:[[@LINE+12]]:40
// CHECK:STDERR: ->     │ fn F[template T: type]({.a = unused a: T.X, .b = unused b: T}) {}
// CHECK:STDERR:        ·                                        ┳━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: member name `X` not found in
// CHECK:STDERR:        ·                                           ┃        `NoX`
// CHECK:STDERR:        ·                                           ┃        [MemberNameNotFoundInInstScope]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   F({.a = 1, .b = {} as NoX});
// CHECK:STDERR:        ·   ─────────────┬─────────────
// CHECK:STDERR:        ·                ╰──┤ in monomorphization of `F(NoX)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[template T: type]({.a = unused a: T.X, .b = unused b: T}) {}

fn Call() {
  F({.a = 1, .b = {} as NoX});
}

// --- todo_fail_calls_out_of_order.carbon

library "[[@TEST_NAME]]";

fn Make(n: i32) -> i32;

fn Call() {
  // The patterns are visited in their order, but `Make(2)` is called first. By
  // docs/design/pattern_matching.md, "Evaluation order", this is ill-formed.
  let {.x = unused x: i32, .y = unused y: i32} = {.y = Make(2), .x = Make(1)};
}
