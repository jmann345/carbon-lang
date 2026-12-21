// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_compound_assign.carbon

// --- add_assign.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

//@dump-sem-ir-begin
impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}
//@dump-sem-ir-end

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += b;
  return m.value;
}
''';

fn Run() -> i32 {
  return Cpp.AddInCpp(30, 12);
}

// --- all_ten.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Bits {
  var value: i32;
  fn Make(n: i32) -> Bits { return {.value = n}; }
}

impl Bits as Core.AddAssignWith(i32) { fn Op(ref self, n: i32) { self.value += n; } }
impl Bits as Core.SubAssignWith(i32) { fn Op(ref self, n: i32) { self.value -= n; } }
impl Bits as Core.MulAssignWith(i32) { fn Op(ref self, n: i32) { self.value *= n; } }
impl Bits as Core.DivAssignWith(i32) { fn Op(ref self, n: i32) { self.value /= n; } }
impl Bits as Core.ModAssignWith(i32) { fn Op(ref self, n: i32) { self.value %= n; } }
impl Bits as Core.BitAndAssignWith(i32) { fn Op(ref self, n: i32) { self.value &= n; } }
impl Bits as Core.BitOrAssignWith(i32) { fn Op(ref self, n: i32) { self.value |= n; } }
impl Bits as Core.BitXorAssignWith(i32) { fn Op(ref self, n: i32) { self.value ^= n; } }
impl Bits as Core.LeftShiftAssignWith(i32) { fn Op(ref self, n: i32) { self.value <<= n; } }
impl Bits as Core.RightShiftAssignWith(i32) { fn Op(ref self, n: i32) { self.value >>= n; } }

inline Cpp '''
inline int AllInCpp() {
  Carbon::Bits b = Carbon::Bits::Make(6);
  b += 2; b -= 1; b *= 3; b /= 2; b %= 7;
  b &= 7; b |= 8; b ^= 1; b <<= 2; b >>= 1;
  return b.value;
}
''';

fn Run() -> i32 {
  return Cpp.AllInCpp();
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline int AddInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += b;
  return m.value;
}
''';

fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  m += 2;
  //@dump-sem-ir-end
  return m.value + Cpp.AddInCpp(30, 12);
}

// --- fail_const_object.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
inline void AddToConst() {
  const Carbon::Meters m = Carbon::Meters::Make(1);
  m += 2;
}
''';

// --- fail_no_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

inline Cpp '''
inline void AddWithoutImpl() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  m += 2;
}
''';
