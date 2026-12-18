// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/probe_nonzero_offset.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/probe_nonzero_offset.carbon

// --- nonzero_offset.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct V {};
struct A : virtual V {
  int a;
};
struct X {
  virtual void f() {}
};
struct Y : A, X {};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}
