// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_probe.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_probe.carbon

// --- add.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddMetersInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Carbon::Meters b = Carbon::Meters::Make(12);
  return (a + b).value;
}
''';

fn Run() -> i32 {
  return Cpp.AddMetersInCpp();
}

// --- carbon_side_after_cpp.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int Touch() { return 1; }
''';

fn Run() -> i32 {
  let a: Meters = Meters.Make(1);
  let b: Meters = Meters.Make(2);
  return (a + b).value + Cpp.Touch();
}

// --- carbon_after_cpp_use.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

impl Meters as Core.AddWith(i32) where .Result = Meters {
  fn Op(self, other: i32) -> Meters {
    return Meters.Make(self.value + other);
  }
}

inline Cpp '''
inline int UseBoth() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a + a).value + (a + 2).value;
}
''';

fn Run() -> i32 {
  let a: Meters = Meters.Make(1);
  return Cpp.UseBoth() + (a + a).value + (a + 5).value;
}

// --- fail_no_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

inline Cpp '''
inline int Sub() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  return (a - a).value;
}
''';

fn Run() -> i32 {
  return Cpp.Sub();
}

// --- mixed_with_cpp_operand.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct Num { int v; };
''';

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Cpp.Num) where .Result = Meters {
  fn Op(self, other: Cpp.Num) -> Meters {
    return Meters.Make(self.value + other.v);
  }
}

inline Cpp '''
inline int AddNum() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Num n = {12};
  return (a + n).value;
}
''';

fn Run() -> i32 {
  let a: Meters = Meters.Make(1);
  let n: Cpp.Num = {.v = 2};
  return Cpp.AddNum() + (a + n).value;
}

// --- all_ten.carbon
library "[[@TEST_NAME]]";

import Cpp;

class B {
  var v: i32;
  fn Make(n: i32) -> B { return {.v = n}; }
}

impl B as Core.SubWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v - o.v); }
}
impl B as Core.MulWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v * o.v); }
}
impl B as Core.DivWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v / o.v); }
}
impl B as Core.ModWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v % o.v); }
}
impl B as Core.BitAndWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v & o.v); }
}
impl B as Core.BitOrWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v | o.v); }
}
impl B as Core.BitXorWith(B) where .Result = B {
  fn Op(self, o: B) -> B { return B.Make(self.v ^ o.v); }
}
impl B as Core.LeftShiftWith(i32) where .Result = B {
  fn Op(self, o: i32) -> B { return B.Make(self.v << o); }
}
impl B as Core.RightShiftWith(i32) where .Result = B {
  fn Op(self, o: i32) -> B { return B.Make(self.v >> o); }
}

inline Cpp '''
inline int All() {
  Carbon::B a = Carbon::B::Make(12);
  Carbon::B b = Carbon::B::Make(5);
  return (a - b).v + (a * b).v + (a / b).v + (a % b).v + (a & b).v +
         (a | b).v + (a ^ b).v + (a << 2).v + (a >> 1).v;
}
''';

fn Run() -> i32 {
  return Cpp.All();
}
