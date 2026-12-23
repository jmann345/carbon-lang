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
// CHECK:STDERR:        ·                                    ━ ┳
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

// --- fail_derived_without_impl.carbon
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
// CHECK:STDERR:        ╭─┤ fail_derived_without_impl.carbon:[[@LINE+16]]:49
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        the class has no
// CHECK:STDERR:        ·                                                    ┃        impl of its own for
// CHECK:STDERR:        ·                                                    ┃        the interface
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
''';

// --- fail_derived_impl_not_defined.carbon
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
impl Derived as HasGet;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_derived_impl_not_defined.carbon:[[@LINE+16]]:49
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        the impl for the
// CHECK:STDERR:        ·                                                    ┃        class is not defined
// CHECK:STDERR:        ·                                                    ┃        yet
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
''';

impl Derived as HasGet {
  fn Get(self: Self) -> i32 { return self.base.b; }
}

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

// --- cpp_class_between.carbon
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

inline Cpp '''
struct D : Carbon::Base {};
''';

base class Derived {
  extend base: Cpp.D;
  impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
}

// Carbon and C++ call the function of `Base`, which is a member of `D`.
fn UseGet(d: Derived) -> i32 { return d.Get(); }

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Derived::Get), int (Carbon::Base::*)() const>::value);
''';

// --- fail_cpp_class_between_ambiguous.carbon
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

inline Cpp '''
struct D : Carbon::Base {};
''';

class Derived {
  extend base: Cpp.D;
  extend impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
}

// CHECK:STDERR:        ╭─┤ fail_cpp_class_between_ambiguous.carbon:[[@LINE+9]]:39
// CHECK:STDERR: ->     │ fn UseGet(d: Derived) -> i32 { return d.Get(); }
// CHECK:STDERR:        ·                                       ┳━━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: ambiguous use of name `Get`
// CHECK:STDERR:        ·                                          ┃        found in multiple extended
// CHECK:STDERR:        ·                                          ┃        scopes
// CHECK:STDERR:        ·                                          ┃        [NameAmbiguousDueToExtend]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UseGet(d: Derived) -> i32 { return d.Get(); }

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_cpp_class_between_ambiguous.carbon:[[@LINE+15]]:49
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        the name is
// CHECK:STDERR:        ·                                                    ┃        ambiguous in Carbon
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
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
// CHECK:STDERR:        ·           ━━━━━━━━━━━━╸╻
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

// --- impl_declared_after_use.carbon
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
template <typename T, typename = void> struct CanGet { static constexpr bool value = false; };
template <typename T> struct CanGet<T, decltype((void)&T::Get)> { static constexpr bool value = true; };
static_assert(!CanGet<Carbon::Derived>::value);
''';

impl Derived as HasGet {
  fn Get(self: Self) -> i32 { return self.base.b; }
}

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Derived::Get), int (Carbon::Derived::*)() const>::value);
''';

// --- fail_adapter_without_impl.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface HasGet { fn Get(self: Self) -> i32; }
class Val { var v: i32; extend impl as HasGet { fn Get(self: Self) -> i32 { return self.v; } } }
class Adapter { extend adapt Val; }
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_adapter_without_impl.carbon:[[@LINE+7]]:49
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Adapter& a) { return a.Get(); }
// CHECK:STDERR:        ·                                               ━ ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: no member named 'Get' in 'Carbon::Main::Adapter' [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Adapter& a) { return a.Get(); }
''';

// --- adapter_own_impl.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface HasGet { fn Get(self: Self) -> i32; }
class Val { var v: i32; extend impl as HasGet { fn Get(self: Self) -> i32 { return self.v; } } }
class Adapter {
  extend adapt Val;
  impl as HasGet { fn Get(unused self: Self) -> i32 { return 7; } }
}
inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Adapter::Get), int (Carbon::Adapter::*)() const>::value);
int UseGet(const Carbon::Adapter& a) { return a.Get(); }
''';
fn Use(a: Adapter) -> i32 { return a.Get(); }

// --- fail_incomplete_interface.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface HasGet;
// CHECK:STDERR:        ╭─┤ fail_incomplete_interface.carbon:[[@LINE+13]]:25
// CHECK:STDERR:        │ interface HasGet;
// CHECK:STDERR:        ·           ───┬──
// CHECK:STDERR:        ·              ╰──┤ interface was forward declared here
// CHECK:STDERR:        ·                 │ [InterfaceForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class Val { var v: i32; extend impl as HasGet; }
// CHECK:STDERR:        ·                         ┳━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                         ┗━━┫ error: `extend impl as` incomplete facet type
// CHECK:STDERR:        ·                            ┃        `HasGet`
// CHECK:STDERR:        ·                            ┃        [ExtendImplAsIncomplete]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Val { var v: i32; extend impl as HasGet; }
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_incomplete_interface.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                    ━ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- fail_mismatched_impl_signature.carbon
library "[[@TEST_NAME]]";
import Cpp;
interface HasGet { fn Get(self: Self) -> i32; }
class Val {
  var v: i32;
  // CHECK:STDERR:        ╭─┤ fail_mismatched_impl_signature.carbon:[[@LINE+22]]:27
  // CHECK:STDERR:        │ interface HasGet { fn Get(self: Self) -> i32; }
  // CHECK:STDERR:        ·                    ┬─────────────────────────
  // CHECK:STDERR:        ·                    ╰──┤ while building thunk to match the signature of this
  // CHECK:STDERR:        ·                       │ function
  // CHECK:STDERR:        ·                       │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │ ... impl as HasGet { fn Get(unused self: Self, extra: i32) -> i32 { return ex...
  // CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: 0 arguments passed to function expecting 1
  // CHECK:STDERR:        ·                         ┃        argument
  // CHECK:STDERR:        ·                         ┃        [CallArgCountMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_mismatched_impl_signature.carbon:[[@LINE+8]]:27
  // CHECK:STDERR: ->     │ ... impl as HasGet { fn Get(unused self: Self, extra: i32) -> i32 { return ex...
  // CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: 0 arguments passed to function expecting 1
  // CHECK:STDERR:        ·                         ┃        argument
  // CHECK:STDERR:        ·                         ┃        [CallArgCountMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend impl as HasGet { fn Get(unused self: Self, extra: i32) -> i32 { return extra; } }
}
inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- namespaced_class_cross_call.carbon
library "[[@TEST_NAME]]";
import Cpp;
namespace N;
interface N.HasGet { fn Get(self: Self) -> i32; }
class N.Val { var v: i32; extend impl as HasGet { fn Get(self: Self) -> i32 { return self.v; } } }
inline Cpp '''
int UseTwice(Carbon::N::Val v) { return v.Get() + v.Get(); }
''';
fn Run() -> i32 { var v: N.Val = {.v = 2}; return Cpp.UseTwice(v); }
fn Use(v: N.Val) -> i32 { return v.Get(); }
