// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/member_arguments.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/member_arguments.carbon

// Members of two classes that have the same name are different generic
// arguments, so each call here needs a specific of its own.

class A {
  class Inner {
    fn G() {}
  }
  fn F() {}
}

class B {
  class Inner {
    fn G() {}
  }
  fn F() {}
}

fn CallG(template T: type) { T.G(); }
fn Call[template T: type](f: T) { f(); }

fn Run() {
  CallG(A.Inner);
  CallG(B.Inner);
  Call(A.F);
  Call(B.F);
}

