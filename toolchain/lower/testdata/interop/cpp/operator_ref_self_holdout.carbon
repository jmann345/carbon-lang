// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operator_ref_self_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operator_ref_self_holdout.carbon

// --- const_member_and_nonmember_ref.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// For a prvalue object only the `const` members are viable. For a non-const
// lvalue object the non-members, whose `K&` binds without adding `const`, are
// better.
struct K {
  int n;
  K& operator+=(int) const;
  K& operator++() const;
};
K& operator+=(K&, int);
K& operator++(K&);
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

fn Use(ref k: Cpp.K, n: i32) {
  AddAssign(ref k, n);
  Inc(ref k);
}
