// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/call_wrong_arg_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/call_wrong_arg_type.carbon

// --- fail_dependent_call_nonconst_arg_wrong_type.carbon
library "[[@TEST_NAME]]";

class X {}
class Y {}
fn F[template G: type](H: G, x: X) {
  // CHECK:STDERR:        ╭─┤ fail_dependent_call_nonconst_arg_wrong_type.carbon:[[@LINE+16]]:5
  // CHECK:STDERR: ->     │   H(x);
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `X` to `Y`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        │ }
  // CHECK:STDERR:        │ fn TakeY(unused y: Y) {}
  // CHECK:STDERR:        ·                 ──┬─
  // CHECK:STDERR:        ·                   ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        │
  // CHECK:STDERR:        │ fn BadCall(x: X) { F(TakeY, x); }
  // CHECK:STDERR:        ·                    ┬
  // CHECK:STDERR:        ·                    ╰──┤ in monomorphization of `F(<type of TakeY>)` here
  // CHECK:STDERR:        ·                       │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  H(x);
}
fn TakeY(unused y: Y) {}

fn BadCall(x: X) { F(TakeY, x); }
