// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/ref_self_operator_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/ref_self_operator_holdout.carbon

// --- fail_member_and_nonmember_ref_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// For a non-const lvalue object the member's implicit object parameter (`A&`)
// and the non-member's `A&` bind with identical conversions. For a prvalue
// object only the members were viable.
struct A {
  A& operator++();
  A& operator+=(int);
};
A& operator++(A&);
A& operator+=(A&, int);
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

fn F(ref a: Cpp.A, n: i32) {
  AddAssign(ref a, n);
  Inc(ref a);
}
