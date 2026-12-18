// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_private_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_private_base.carbon

// --- override_private_base.carbon
library "[[@TEST_NAME]]";

import Cpp;

// `X` is the primary base of `Z`, at offset 0, so this pins that the vtable
// slot for `f` dispatches to the Carbon override, not any offset arithmetic.
inline Cpp '''
struct X {
  virtual void f() {}
};
struct Y : private X {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

fn Call(z: Z*) {
  z->CallF();
}
