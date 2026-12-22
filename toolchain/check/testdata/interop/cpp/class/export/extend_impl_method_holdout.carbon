// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/extend_impl_method_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/extend_impl_method_holdout.carbon

// --- fail_forward_declared_extend_impl.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  extend impl as HasGet;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_forward_declared_extend_impl.carbon:[[@LINE+14]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                    ─ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_forward_declared_extend_impl.carbon:[[@LINE-12]]:3
// CHECK:STDERR: ->     │   extend impl as HasGet;
// CHECK:STDERR:        ·   ━━━━━━━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: impl declared but not defined [ImplMissingDefinition]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- derived_through_base_extend_impl.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

base class Base {
  var b: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.b; }
  }
}

class Derived {
  extend base: Base;
}

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Derived::Get), int (Carbon::Base::*)() const>::value);
int UseGet(const Carbon::Derived& d) { return d.Get(); }
''';

// --- derived_separate_impl.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

base class Base {
  var b: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.b; }
  }
}

class Derived {
  extend base: Base;
  var d: i32;
  impl as HasGet {
    fn Get(self: Self) -> i32 { return self.d; }
  }
}

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Derived::Get), int (Carbon::Derived::*)() const>::value);
int UseGet(const Carbon::Derived& d) { return d.Get(); }
''';

fn Run() -> i32 {
  var d: Derived = {.base = {.b = 1}, .d = 2};
  return d.Get();
}

// --- cpp_derived_class.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface HasGet { fn Get(self: Self) -> i32; }
base class Val {
  var v: i32;
  extend impl as HasGet { fn Get(self: Self) -> i32 { return self.v; } }
}
inline Cpp '''
struct D : Carbon::Val { int Twice() const { return Get() * 2; } };
int UseD(const D& d) { return d.Get() + d.Twice(); }
''';

// --- fail_assoc_constant.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface Z { let T: type; fn Get(self: Self) -> i32; }
class Val {
  var v: i32;
  extend impl as Z where .T = i32 { fn Get(self: Self) -> i32 { return self.v; } }
}
inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ╭─┤ fail_assoc_constant.carbon:[[@LINE+7]]:24
// CHECK:STDERR: ->     │ using U = Carbon::Val::T;
// CHECK:STDERR:        ·           ────────────╴╻
// CHECK:STDERR:        ·                        ┗━━┫ error: no type named 'T' in 'Carbon::Main::Val'
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
using U = Carbon::Val::T;
''';

// --- fail_bad_return_type.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface HasGet { fn Get(self: Self) -> i32; }
class Val {
  var v: i32;
  // CHECK:STDERR:        ╭─┤ fail_bad_return_type.carbon:[[@LINE+8]]:49
  // CHECK:STDERR: ->     │   extend impl as HasGet { fn Get(self: Self) -> Undeclared { return self.v; } }
  // CHECK:STDERR:        ·                                                 ┳━━━━━━━━━
  // CHECK:STDERR:        ·                                                 ┗━━┫ error: name `Undeclared`
  // CHECK:STDERR:        ·                                                    ┃        not found
  // CHECK:STDERR:        ·                                                    ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend impl as HasGet { fn Get(self: Self) -> Undeclared { return self.v; } }
}
inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';
