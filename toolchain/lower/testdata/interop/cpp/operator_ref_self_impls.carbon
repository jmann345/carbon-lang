// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operator_ref_self_impls.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operator_ref_self_impls.carbon

// --- fallback.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct C {
  int n;
  C& operator+=(const U&&);
};
''';

// The C++ impl of `Core.AddAssignWith(Cpp.U)` is called, and the address of
// `c` is passed as the object of `operator+=`.
fn AddAssign(ref c: Cpp.C, ref u: Cpp.U) {
  c += u;
}

// --- generic.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct G {
  int n;
  G& operator+=(int);
  G& operator++();
};
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

// The address of `g` reaches each operator's object.
fn Use(ref g: Cpp.G, n: i32) {
  AddAssign(ref g, n);
  Inc(ref g);
}
