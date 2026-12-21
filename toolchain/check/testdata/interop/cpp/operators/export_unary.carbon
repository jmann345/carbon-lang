// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_unary.carbon

// --- negate.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

//@dump-sem-ir-begin
impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
//@dump-sem-ir-end

inline Cpp '''
inline int NegateInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  return (-m).value;
}
''';

fn Run() -> i32 {
  return Cpp.NegateInCpp(-42);
}

// --- all_four.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Bits {
  var value: i32;
  fn Make(n: i32) -> Bits { return {.value = n}; }
}

impl Bits as Core.Negate where .Result = Bits {
  fn Op(self) -> Bits { return {.value = -self.value}; }
}
impl Bits as Core.BitComplement where .Result = i32 {
  fn Op(self) -> i32 { return ^self.value; }
}
impl Bits as Core.Inc { fn Op(ref self) { ++self.value; } }
impl Bits as Core.Dec { fn Op(ref self) { --self.value; } }

inline Cpp '''
inline int AllInCpp() {
  Carbon::Bits b = Carbon::Bits::Make(5);
  ++b; ++b; --b;
  Carbon::Bits n = -b;
  return ~n;
}
''';

fn Run() -> i32 {
  return Cpp.AllInCpp();
}

// --- unary_and_binary_minus.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.SubWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value - n}; }
}

inline Cpp '''
inline int BothInCpp(int a, int b) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  return (-(m - b)).value;
}
''';

fn Run() -> i32 {
  return Cpp.BothInCpp(2, 44);
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}
impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline int UseInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  ++m;
  return (-m).value;
}
''';

fn Run() -> i32 {
  var m: Meters = Meters.Make(1);
  //@dump-sem-ir-begin
  ++m;
  let n: Meters = -m;
  //@dump-sem-ir-end
  return n.value + Cpp.UseInCpp(-43);
}

// --- fail_postfix.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline void PostfixInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  m++;
}
''';

// --- fail_const_object.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline void IncConst() {
  const Carbon::Meters m = Carbon::Meters::Make(1);
  ++m;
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
inline void UnaryWithoutImpl() {
  Carbon::Meters m = Carbon::Meters::Make(1);
  -m;
  ~m;
  ++m;
  --m;
}
''';
