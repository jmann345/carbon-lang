// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/imported_error_condition.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/imported_error_condition.carbon

// --- fail_message.carbon
library "message";

// CHECK:STDERR:        ╭─┤ fail_message.carbon:[[@LINE+6]]:16
// CHECK:STDERR: ->     │ fn BadSig() -> Nope;
// CHECK:STDERR:        ·                ━━┳━
// CHECK:STDERR:        ·                  ┗━━┫ error: name `Nope` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn BadSig() -> Nope;
choice Two { None, Pair(a: i32, b: i32) }

// --- use.carbon
library "use";
import library "message";

// The pattern is valid until the first element is tested. An error there
// must still leave a definition for the second element in the success block.
fn Consume(unused v: i32) {}
fn Read(s: (i32, i32)) {
  match (s) {
    case (BadSig(), n: i32) => { Consume(n); }
    default => {}
  }
}

fn ReadPair(s: Two) {
  if (let .Pair(BadSig(), n: i32) = s) { Consume(n); }
}
