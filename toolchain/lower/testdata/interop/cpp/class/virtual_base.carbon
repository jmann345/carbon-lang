// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_base.carbon

// --- diamond.h
struct V { int v; };
struct L : virtual V { int l; };
struct R : virtual V { int r; };
struct D : L, R { int d; };

// --- convert.carbon
library "[[@TEST_NAME]]";

import Cpp library "diamond.h";

fn DToV(d: Cpp.D*) -> Cpp.V* {
  return d;
}

fn LToV(l: Cpp.L*) -> Cpp.V* {
  return l;
}

fn DToL(d: Cpp.D*) -> Cpp.L* {
  return d;
}

fn ReadV(d: Cpp.D*) -> i32 {
  return d->v;
}

fn ReadValueV(d: Cpp.D) -> i32 {
  return d.v;
}
