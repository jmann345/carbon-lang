// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/self/fail_self_implicit_list_thunk.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/self/fail_self_implicit_list_thunk.carbon

// An impl function whose `self` is in the implicit parameter list is called
// through a thunk, which gets an error in place of the call.

// --- fail_operator.carbon
library "[[@TEST_NAME]]";

class N { var v: i32; }

impl N as Core.AddWith(i32) where .Result = N {
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+21]]:9
  // CHECK:STDERR: ->     │   fn Op[self: Self](o: i32) -> N;
  // CHECK:STDERR:        ·         ━━━━━┳━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: `self` must be declared in the explicit parameter list
  // CHECK:STDERR:        ·                 ┃        [SelfInImplicitParamList]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   fn Op[self: Self](o: i32) -> N;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: member name of type `<type of Op>` in compound member access is
  // CHECK:STDERR:        ·      ┃        not an instance member or an interface member
  // CHECK:STDERR:        ·      ┃        [CompoundMemberAccessDoesNotUseBase]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/operators/arithmetic.carbon
  // CHECK:STDERR:        │   fn Op(self, other: Other) -> Result;
  // CHECK:STDERR:        ·   ─────────────┬──────────────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Op[self: Self](o: i32) -> N;
}

// CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+9]]:26
// CHECK:STDERR: ->     │ fn F(n: N) -> N { return n + (1 as i32); }
// CHECK:STDERR:        ·                          ┳━━━━━━━━━━━━━
// CHECK:STDERR:        ·                          ┗━━┫ error: member name of type `<type of Op>` in
// CHECK:STDERR:        ·                             ┃        compound member access is not an instance
// CHECK:STDERR:        ·                             ┃        member or an interface member
// CHECK:STDERR:        ·                             ┃        [CompoundMemberAccessDoesNotUseBase]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(n: N) -> N { return n + (1 as i32); }
