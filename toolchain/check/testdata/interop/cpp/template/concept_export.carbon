// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/concept_export.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/concept_export.carbon

// --- concept_export_valid.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

interface ScaleWith(U: type) {
  fn Scale(self: Self, u: U) -> i32;
}

constraint GetAndScale {
  extend HasGet;
  extend ScaleWith(i32);
}

class Val {
  var v: i32;
}

impl Val as HasGet {
  fn Get(self: Self) -> i32 {
    return self.v;
  }
}

impl Val as ScaleWith(i32) {
  fn Scale(self: Self, u: i32) -> i32 {
    return self.v * u;
  }
}

class Empty {}

inline Cpp '''
static_assert(Carbon::HasGet<Carbon::Val>);
static_assert(!Carbon::HasGet<Carbon::Empty>);
static_assert(Carbon::ScaleWith<Carbon::Val, int>);
static_assert(!Carbon::ScaleWith<Carbon::Val, bool>);
static_assert(Carbon::GetAndScale<Carbon::Val>);
static_assert(!Carbon::GetAndScale<Carbon::Empty>);

template <typename T>
  requires Carbon::HasGet<T>
int UseGet(T t) {
  return t.Get();
}
''';

fn CallValid() -> i32 {
  var x: Val = {.v = 5};
  return Cpp.UseGet(x);
}

// --- fail_concept_not_satisfied.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Empty {}

inline Cpp '''
template <typename T>
  requires Carbon::HasGet<T>
int UseGet(T t) {
  return t.Get();
}

int CallInvalid() {
  Carbon::Empty e;
  return UseGet(e);
}
''';
