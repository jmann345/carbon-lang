// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_subscript.carbon

// --- at.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

//@dump-sem-ir-begin
impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}
//@dump-sem-ir-end

inline Cpp '''
inline int IndexInCpp(int a, int b) {
  Carbon::Ramp r = Carbon::Ramp::Make(a);
  return r[b];
}
''';

fn Run() -> i32 {
  return Cpp.IndexInCpp(40, 2);
}

// --- two_subscript_types.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}
impl Ramp as Core.IndexWith(bool) where .ElementType = bool {
  fn At(unused self, b: bool) -> bool { return b; }
}

inline Cpp '''
inline int BothInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(40);
  return r[true] ? r[2] : 0;
}
''';

fn Run() -> i32 {
  return Cpp.BothInCpp();
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexInCpp(int a, int b) {
  Carbon::Ramp r = Carbon::Ramp::Make(a);
  return r[b];
}
''';

fn Run() -> i32 {
  let r: Ramp = Ramp.Make(1);
  let i: i32 = 2;
  //@dump-sem-ir-begin
  let x: i32 = r[i];
  //@dump-sem-ir-end
  return x + Cpp.IndexInCpp(30, 9);
}

// --- derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
struct D : Carbon::Ramp {};
inline D MakeD(int v) { return {Carbon::Ramp::Make(v)}; }
inline int IndexDerivedInCpp(int a, int b) {
  D d = MakeD(a);
  return d[b];
}
''';

// A C++ class derived from `Ramp` reaches the export through its base, so
// Carbon's `d[i]` calls the export.
fn Run() -> i32 {
  let d: Cpp.D = Cpp.MakeD(1);
  let i: i32 = 2;
  //@dump-sem-ir-begin
  let x: i32 = d[i];
  //@dump-sem-ir-end
  return x + Cpp.IndexDerivedInCpp(30, 9);
}

// --- fail_assign_through_subscript.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

// `At` returns its element by value, so C++ cannot assign through it.
inline Cpp '''
inline void AssignInCpp() {
  Carbon::Ramp r = Carbon::Ramp::Make(1);
  r[0] = 3;
}
''';

// --- fail_indirect_index_only.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Cell {
  var ptr: i32*;
  fn Make(p: i32*) -> Cell { return {.ptr = p}; }
}

// Only `IndirectIndexWith`; the `IndexWith` that the prelude gives it is a
// generic impl, which is not exported.
impl Cell as Core.IndirectIndexWith(i32) where .ElementType = i32 {
  fn Ref(self, unused i: i32) -> ref i32 { return *self.ptr; }
}

inline Cpp '''
inline int IndexCellInCpp() {
  int n = 1;
  Carbon::Cell c = Carbon::Cell::Make(&n);
  return c[0];
}
''';

// --- fail_no_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

inline Cpp '''
inline int IndexWithoutImpl() {
  Carbon::Ramp r = Carbon::Ramp::Make(1);
  return r[0];
}
''';
