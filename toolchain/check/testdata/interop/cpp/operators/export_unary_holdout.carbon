// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary_holdout.carbon

// --- meters.carbon
library "meters";

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}
impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

// --- generic_first_cross_library.carbon
library "[[@TEST_NAME]]";

import library "meters";
import Cpp;

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Neg[T: Core.Negate where .Result = Meters](t: T) -> Meters { return -t; }
fn Sub[T: Core.SubWith(i32) where .Result = Meters](t: T, n: i32) -> Meters {
  return t - n;
}
fn Bump[T: Core.Inc](ref t: T) { ++t; }

// No Carbon impl has `Self` `Cpp.D`, so each witness comes from C++. The first
// lookup of `operator-` in `Meters` comes from impl lookup for `Core.Negate`,
// and that one answer must also hold the `SubWith` export from the "meters"
// library.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(10);
  //@dump-sem-ir-begin
  let n: Meters = Neg(d);
  let s: Meters = Sub(d, 3);
  Bump(ref d);
  //@dump-sem-ir-end
  return n.value + s.value + d.value;
}

// --- cpp_first_cross_library.carbon
library "[[@TEST_NAME]]";

import library "meters";
import Cpp;

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
inline int MinusInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(10);
  D d = MakeD(3);
  ++d;
  return (-(m - 2)).value + (-d).value + (d - 1).value;
}
''';

fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(1);
  let five: i32 = 5;
  //@dump-sem-ir-begin
  let n: Meters = -d;
  let s: Meters = d - five;
  //@dump-sem-ir-end
  return n.value + s.value + Cpp.MinusInCpp();
}

// --- fail_negate_impl_error.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}
impl Meters as Core.Negate where .Result = Undeclared {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}

inline Cpp '''
inline int MinusInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(30);
  return (m - 2).value + (-m).value;
}
''';

fn Run() -> i32 {
  return Cpp.MinusInCpp();
}

// --- fail_use_inc_result.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline void UseIncResult() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  Carbon::Meters& r = ++m;
}
''';
