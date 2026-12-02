// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/builtins/pointer_eq.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/builtins/pointer_eq.carbon

fn Eq[T: type](a: T*, b: T*) -> bool = "pointer.eq";
fn Neq[T: type](a: T*, b: T*) -> bool = "pointer.neq";

class C {}

fn Same(a: C*, b: C*) -> bool {
  return Eq(a, b);
}

fn Different(a: C*, b: C*) -> bool {
  return Neq(a, b);
}
