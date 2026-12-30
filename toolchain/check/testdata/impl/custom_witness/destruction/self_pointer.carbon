// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/self_pointer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/self_pointer.carbon

// A pointer member is destroyed trivially, so finding the destructor of a class
// with a pointer to itself doesn't look the class up again.

// --- self_pointer.carbon
library "[[@TEST_NAME]]";

class N { var next: N*; }

fn F() {
  N as Core.Destroy;
}

// --- mutual_pointers.carbon
library "[[@TEST_NAME]]";

class B;
class A { var b: B*; }
class B { var a: A*; }

fn F() {
  A as Core.Destroy;
  B as Core.Destroy;
}
