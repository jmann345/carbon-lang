// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/shift_other_signedness.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/shift_other_signedness.carbon

// Constant shifts by a count of the other signedness.

// --- constant.carbon
library "[[@TEST_NAME]]";

// Logical for an unsigned value, arithmetic for a signed one.
let a: array((), (0xF0 as u8) >> (4 as i64)) = ((), (), (), (), (), (), (), (), (), (), (), (), (), (), ());
let b: array((), -((-128 as i8) >> (7 as u64))) = ((),);

// --- fail_count_too_large.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_count_too_large.carbon:[[@LINE+7]]:14
// CHECK:STDERR: ->     │ let c: i16 = (1 as i16) << (16 as u64);
// CHECK:STDERR:        ·              ━━━━━━━━┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: shift distance >= type width of 16 in `1 << 16`
// CHECK:STDERR:        ·                         ┃        [CompileTimeShiftOutOfRange]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let c: i16 = (1 as i16) << (16 as u64);
