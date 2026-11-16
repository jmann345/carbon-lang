// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/overload/fail_member_redecl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/overload/fail_member_redecl.carbon

// Member identity is parameter-type equality: a marked declaration whose
// parameter types match an existing member is a redeclaration of that member
// and keeps every redeclaration-matching diagnostic (D-OV-3, proposal #3763).

// --- fail_name_differs.carbon

library "[[@TEST_NAME]]";

overload fn F(a: i32);

// Same types means the same member; the binding name differs.
// CHECK:STDERR:        ╭─┤ fail_name_differs.carbon:[[@LINE+12]]:22
// CHECK:STDERR:        │ overload fn F(a: i32);
// CHECK:STDERR:        ·               ───┬──
// CHECK:STDERR:        ·                  ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                     │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ overload fn F(unused b: i32) {}
// CHECK:STDERR:        ·                      ━━━┳━━
// CHECK:STDERR:        ·                         ┗━━┫ error: redeclaration differs at parameter 1
// CHECK:STDERR:        ·                            ┃        [RedeclParamDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
overload fn F(unused b: i32) {}

// --- fail_return_type.carbon

library "[[@TEST_NAME]]";

overload fn F(x: i32) -> i32;

// No overloading on return type.
// CHECK:STDERR:        ╭─┤ fail_return_type.carbon:[[@LINE+12]]:1
// CHECK:STDERR:        │ overload fn F(x: i32) -> i32;
// CHECK:STDERR:        · ──────────────┬──────────────
// CHECK:STDERR:        ·               ╰──┤ previously declared with return type `i32`
// CHECK:STDERR:        ·                  │ [FunctionRedeclReturnTypePrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ overload fn F(x: i32) -> bool;
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: function redeclaration differs because return type is `bool`
// CHECK:STDERR:        ·            ┃        [FunctionRedeclReturnTypeDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
overload fn F(x: i32) -> bool;

// --- fail_redefinition.carbon

library "[[@TEST_NAME]]";

overload fn F(unused x: i32) -> i32 { return 1; }

// CHECK:STDERR:        ╭─┤ fail_redefinition.carbon:[[@LINE+10]]:1
// CHECK:STDERR:        │ overload fn F(unused x: i32) -> i32 { return 1; }
// CHECK:STDERR:        · ──────────────────┬──────────────────
// CHECK:STDERR:        ·                   ╰──┤ previously defined here [RedeclPrevDef]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ overload fn F(unused x: i32) -> i32 { return 2; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: redefinition of `fn F` [RedeclRedef]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
overload fn F(unused x: i32) -> i32 { return 2; }

// --- fail_redundant.carbon

library "[[@TEST_NAME]]";

overload fn F(x: i32) -> i32;

// CHECK:STDERR:        ╭─┤ fail_redundant.carbon:[[@LINE+10]]:1
// CHECK:STDERR:        │ overload fn F(x: i32) -> i32;
// CHECK:STDERR:        · ──────────────┬──────────────
// CHECK:STDERR:        ·               ╰──┤ previously declared here [RedeclPrevDecl]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ overload fn F(x: i32) -> i32;
// CHECK:STDERR:        · ━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: redeclaration of `fn F` is redundant [RedeclRedundant]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
overload fn F(x: i32) -> i32;
