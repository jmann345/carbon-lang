// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export.carbon

// --- arithmetic_and_comparison.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var v: i32;
  fn Make(n: i32) -> Meters { return {.v = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters { return Meters.Make(self.v + other.v); }
}

impl Meters as Core.SubWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters { return Meters.Make(self.v - other.v); }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return Meters.Make(-self.v); }
}

impl Meters as Core.AddAssignWith(Meters) {
  fn Op(ref self, other: Meters) { self.v += other.v; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.v == other.v; }
}

inline Cpp '''
inline int UseMeters() {
  Carbon::Meters a = Carbon::Meters::Make(10);
  Carbon::Meters b = Carbon::Meters::Make(4);
  a += b;
  Carbon::Meters c = (a + b) - (-b);
  return (a != b && c == c) ? c.v : -1;
}
''';

//@dump-sem-ir-begin
fn Run() -> i32 {
  return Cpp.UseMeters();
}
//@dump-sem-ir-end

// --- isolation_no_leak_to_carbon.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Box {
  var v: i32;
}

impl Box as Core.AddWith(Box) where .Result = Box {
  fn Op(self, other: Box) -> Box { return {.v = self.v + other.v}; }
}

inline Cpp '''
struct CppTag {
  int k;
};
inline int UseBoxInCpp(Carbon::Box a, Carbon::Box b) {
  return (a + b).v;
}
''';

fn UseBoxAfterExport(a: Box, t: Cpp.CppTag) -> i32 {
  return (a + a).v + t.k;
}
