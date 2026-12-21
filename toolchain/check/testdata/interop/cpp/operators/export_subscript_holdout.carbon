// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript_holdout.carbon

// --- ramp.carbon
library "ramp";

base class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}
impl Ramp as Core.IndexWith(bool) where .ElementType = i32 {
  fn At(self, b: bool) -> ElementType { return if b then self.start else 0; }
}

// --- cpp_first_cross_library.carbon
library "[[@TEST_NAME]]";

import library "ramp";
import Cpp;

inline Cpp '''
struct D : Carbon::Ramp {};
inline D MakeD(int v) { return {Carbon::Ramp::Make(v)}; }
inline int IndexInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  D d = MakeD(2);
  return r[10] + r[true] + d[0] + d[false];
}
''';

fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let d: Cpp.D = Cpp.MakeD(3);
  let i: i32 = 4;
  let b: bool = true;
  //@dump-sem-ir-begin
  let x: i32 = r[b];
  let y: i32 = d[i];
  let z: i32 = d[b];
  //@dump-sem-ir-end
  return x + y + z + Cpp.IndexInCpp();
}

// --- converted_cpp_subscript.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Key {
  int k;
  operator int() const { return k; }
};
inline Key MakeKey(int k) { return {k}; }
''';

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexByKeyInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  return r[MakeKey(12)];
}
''';

// No `IndexWith(Cpp.Key)` impl exists. C++ reaches the `IndexWith(i32)` export
// through `Key`'s conversion, so Carbon's `r[key]` calls that export.
fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let key: Cpp.Key = Cpp.MakeKey(2);
  //@dump-sem-ir-begin
  let x: i32 = r[key];
  //@dump-sem-ir-end
  return x + Cpp.IndexByKeyInCpp();
}

// --- fail_impl_error.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = Undeclared {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  return r[0];
}
''';

fn Run() -> i32 {
  return Cpp.IndexInCpp();
}
