// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/alias_thunk_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/alias_thunk_generic.carbon

// --- return_type.carbon
library "[[@TEST_NAME]]";

// A function of a generic `impl` that is an alias of a method of a generic
// class, whose return type converts to the interface's, gets a thunk.
interface GetLong { fn Get(self) -> i64; }

class Box(T: type) {
  var n: i32;
  fn Get32(self) -> i32 { return self.n; }
}

impl forall [T: type] Box(T) as GetLong { alias Get = Box(T).Get32; }

fn Use(b: Box(bool)) -> i64 { return b.(GetLong.Get)(); }

// --- param_type.carbon
library "[[@TEST_NAME]]";

// The same with a parameter type that the thunk converts.
interface Scale { fn By(self, k: i32) -> i64; }

class Box(T: type) {
  var n: i32;
  fn Times(self, k: i64) -> i32 { return self.n * (k as i32); }
}

impl forall [T: type] Box(T) as Scale { alias By = Box(T).Times; }

fn Use(b: Box(i64)) -> i64 { return b.(Scale.By)(3); }
