// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_comparison.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_comparison.carbon

// --- eq.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
  fn NotEqual(self, other: Meters) -> bool {
    return self.value != other.value;
  }
}

inline Cpp '''
inline bool SameInCpp(int a, int b) {
  return Carbon::Meters::Make(a) == Carbon::Meters::Make(b);
}
inline bool DifferentInCpp(int a, int b) {
  return Carbon::Meters::Make(a) != Carbon::Meters::Make(b);
}
''';

fn Run() -> bool {
  return Cpp.SameInCpp(1, 1) and Cpp.DifferentInCpp(1, 2);
}

// --- default_not_equal.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline bool DifferentInCpp(int a, int b) {
  return Carbon::Meters::Make(a) != Carbon::Meters::Make(b);
}
''';

fn Run() -> bool {
  return Cpp.DifferentInCpp(1, 2);
}

// --- ordered.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.OrderedWith(Meters) {
  fn Less(self, other: Meters) -> bool { return self.value < other.value; }
  fn LessOrEquivalent(self, other: Meters) -> bool {
    return self.value <= other.value;
  }
  fn Greater(self, other: Meters) -> bool { return self.value > other.value; }
  fn GreaterOrEquivalent(self, other: Meters) -> bool {
    return self.value >= other.value;
  }
}

inline Cpp '''
inline int CountTrue(int a, int b) {
  Carbon::Meters x = Carbon::Meters::Make(a);
  Carbon::Meters y = Carbon::Meters::Make(b);
  return (x < y) + (x <= y) + (x > y) + (x >= y);
}
''';

fn Run() -> i32 {
  return Cpp.CountTrue(1, 2);
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline bool SameInCpp(int a, int b) {
  return Carbon::Meters::Make(a) == Carbon::Meters::Make(b);
}
''';

fn Run() -> bool {
  //@dump-sem-ir-begin
  let same: bool = Meters.Make(1) == Meters.Make(1);
  //@dump-sem-ir-end
  return same and Cpp.SameInCpp(1, 1);
}

// --- reversed_mixed.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(i32) {
  fn Equal(self, other: i32) -> bool { return self.value == other; }
}

inline Cpp '''
inline bool BothWays(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  return m == a && a == m;
}
''';

fn Run() -> bool {
  return Cpp.BothWays(3);
}

// --- fail_no_ordered_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline bool LessInCpp() {
  return Carbon::Meters::Make(1) < Carbon::Meters::Make(2);
}
''';
