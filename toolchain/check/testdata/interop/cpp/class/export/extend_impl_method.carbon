// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/extend_impl_method.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/extend_impl_method.carbon

// --- method.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
  fn Set(ref self: Self, v: i32);
}

class Val {
  var v: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.v; }
    fn Set(ref self: Self, v: i32) { self.v = v; }
  }
}

inline Cpp '''
int UseLValue() {
  Carbon::Val v;
  v.Set(3);
  return v.Get();
}
int UseConst(const Carbon::Val& v) { return v.Get(); }
int UseRValue() { return Carbon::Val().Get(); }
''';

fn Run() -> i32 {
  var v: Val = {.v = 1};
  v.Set(2);
  return Cpp.UseLValue() + Cpp.UseConst(v) + v.Get();
}

// --- fail_const_ref_method.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasSet {
  fn Set(ref self: Self, v: i32);
}

class Val {
  var v: i32;
  extend impl as HasSet {
    fn Set(ref self: Self, v: i32) { self.v = v; }
  }
}

inline Cpp '''
void SetConst(const Carbon::Val& v) { v.Set(1); }
''';

// --- fail_not_extended.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- own_member_first.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  fn Get(self: Self) -> i32 { return 1; }
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return 2; }
  }
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- fail_ambiguous.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface A {
  fn Get(self: Self) -> i32;
}
interface B {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  extend impl as A {
    fn Get(self: Self) -> i32 { return 1; }
  }
  extend impl as B {
    fn Get(self: Self) -> i32 { return 2; }
  }
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- two_interfaces.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface A {
  fn GetA(self: Self) -> i32;
}
interface B {
  fn GetB(self: Self) -> i32;
}

class Val {
  var v: i32;
  extend impl as A {
    fn GetA(self: Self) -> i32 { return 1; }
  }
  extend impl as B {
    fn GetB(self: Self) -> i32 { return 2; }
  }
}

inline Cpp '''
int UseBoth(Carbon::Val v) { return v.GetA() + v.GetB(); }
''';

// --- fail_todo_default_fn.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  default fn Get(self: Self) -> i32 { return 7; }
}

class Val {
  var v: i32;
  extend impl as HasGet {}
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- fail_todo_generic_interface.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Holds(T: type) {
  fn Get(self: Self) -> T;
}

class Val {
  var v: i32;
  extend impl as Holds(i32) {
    fn Get(self: Self) -> i32 { return self.v; }
  }
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- static_function.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Make {
  fn Create() -> i32;
}

class Val {
  var v: i32;
  extend impl as Make {
    fn Create() -> i32 { return 4; }
  }
}

inline Cpp '''
int UseCreate() { return Carbon::Val::Create(); }
''';

// --- other_library_def.carbon
library "[[@TEST_NAME]]";

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.v; }
  }
}

// --- other_library_use.carbon
library "[[@TEST_NAME]]";
import Cpp;
import library "other_library_def";

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

fn Run() -> i32 {
  var v: Val = {.v = 5};
  return Cpp.UseGet(v);
}
