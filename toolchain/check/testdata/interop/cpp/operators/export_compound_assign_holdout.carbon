// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign_holdout.carbon

// --- generic_derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Accumulate[T: Core.AddAssignWith(i32)](ref t: T, n: i32) {
  t += n;
}

// No Carbon impl has `Self` `Cpp.D`, so the witness comes from C++, which
// reaches the base's export by a derived-to-base conversion of the object.
fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(40);
  //@dump-sem-ir-begin
  Accumulate(ref d, 2);
  //@dump-sem-ir-end
  return d.value;
}

// --- generic_carbon_class_cpp_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int v; };
inline X MakeX(int v) { return {v}; }
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(Cpp.X) {
  fn Op(ref self, x: Cpp.X) { self.value += x.v; }
}

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += MakeX(b);
  return m.value;
}
''';

fn AccumulateX[T: Core.AddAssignWith(Cpp.X)](ref t: T, x: Cpp.X) {
  t += x;
}

// C++ used `m += x` above, so impl lookup also asks C++. The `&`-qualified
// export is not viable for a Carbon object, so the Carbon impl's witness is
// used.
fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  AccumulateX(ref m, Cpp.MakeX(2));
  //@dump-sem-ir-end
  return m.value + Cpp.AddInCpp(30, 12);
}

// --- fail_impl_missing_op.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {}

inline Cpp '''
inline void AddWithBrokenImpl() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  m += 2;
}
''';
