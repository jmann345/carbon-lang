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
  Cpp.UseLValue();
  Cpp.UseRValue();
  return Cpp.UseConst(v);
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
// CHECK:STDERR:        ╭─┤ fail_const_ref_method.carbon:[[@LINE+16]]:39
// CHECK:STDERR:        │     fn Set(ref self: Self, v: i32) { self.v = v; }
// CHECK:STDERR:        ·                                    ┬
// CHECK:STDERR:        ·                                    ╰──┤ 'Set' declared here
// CHECK:STDERR:        ·                                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void SetConst(const Carbon::Val& v) { v.Set(1); }
// CHECK:STDERR:        ·                                       ┳
// CHECK:STDERR:        ·                                       ┗━━┫ error: 'this' argument to member
// CHECK:STDERR:        ·                                          ┃        function 'Set' has type 'const
// CHECK:STDERR:        ·                                          ┃        Carbon::Val' (aka 'const
// CHECK:STDERR:        ·                                          ┃        Carbon::Main::Val'), but
// CHECK:STDERR:        ·                                          ┃        function is not marked const
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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
// CHECK:STDERR:        ╭─┤ fail_not_extended.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                    ━ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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
  // CHECK:STDERR:        ╭─┤ own_member_first.carbon:[[@LINE+6]]:10
  // CHECK:STDERR: ->     │   fn Get(self: Self) -> i32 { return 1; }
  // CHECK:STDERR:        ·          ━━━━━┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Get(self: Self) -> i32 { return 1; }
  extend impl as HasGet {
    // CHECK:STDERR:        ╭─┤ own_member_first.carbon:[[@LINE+6]]:12
    // CHECK:STDERR: ->     │     fn Get(self: Self) -> i32 { return 2; }
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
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
    // CHECK:STDERR:        ╭─┤ fail_ambiguous.carbon:[[@LINE+6]]:12
    // CHECK:STDERR: ->     │     fn Get(self: Self) -> i32 { return 1; }
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Get(self: Self) -> i32 { return 1; }
  }
  extend impl as B {
    // CHECK:STDERR:        ╭─┤ fail_ambiguous.carbon:[[@LINE+6]]:12
    // CHECK:STDERR: ->     │     fn Get(self: Self) -> i32 { return 2; }
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Get(self: Self) -> i32 { return 2; }
  }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_ambiguous.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                    ━ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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
    // CHECK:STDERR:        ╭─┤ two_interfaces.carbon:[[@LINE+6]]:13
    // CHECK:STDERR: ->     │     fn GetA(self: Self) -> i32 { return 1; }
    // CHECK:STDERR:        ·             ━━━━━┳━━━━
    // CHECK:STDERR:        ·                  ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn GetA(self: Self) -> i32 { return 1; }
  }
  extend impl as B {
    // CHECK:STDERR:        ╭─┤ two_interfaces.carbon:[[@LINE+6]]:13
    // CHECK:STDERR: ->     │     fn GetB(self: Self) -> i32 { return 2; }
    // CHECK:STDERR:        ·             ━━━━━┳━━━━
    // CHECK:STDERR:        ·                  ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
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
  // CHECK:STDERR:        ╭─┤ fail_todo_default_fn.carbon:[[@LINE+6]]:18
  // CHECK:STDERR: ->     │   default fn Get(self: Self) -> i32 { return 7; }
  // CHECK:STDERR:        ·                  ━━━━━┳━━━━
  // CHECK:STDERR:        ·                       ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  default fn Get(self: Self) -> i32 { return 7; }
}

class Val {
  var v: i32;
  extend impl as HasGet {}
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_default_fn.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                    ━ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                    ━ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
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

// --- impl_and_base_calls_base.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  fn Get(self: Self) -> i32 { return self.b; }
  var b: i32;
}

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  extend base: Base;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.base.b; }
  }
}

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Val::Get), int (Carbon::Base::*)() const>::value);
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- base_private_hidden.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  private fn Get(self: Self) -> i32 { return self.b; }
  var b: i32;
}

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  extend base: Base;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.base.b; }
  }
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

fn Run() -> i32 {
  var v: Val = {.base = {.b = 4}};
  return v.Get();
}

// --- fail_base_protected.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  protected fn Get(self: Self) -> i32 { return self.b; }
  var b: i32;
}

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  extend base: Base;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.base.b; }
  }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_base_protected.carbon:[[@LINE+13]]:38
// CHECK:STDERR:        │   protected fn Get(self: Self) -> i32 { return self.b; }
// CHECK:STDERR:        ·                                       ┬
// CHECK:STDERR:        ·                                       ╰──┤ implicitly declared protected here
// CHECK:STDERR:        ·                                          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(); }
// CHECK:STDERR:        ·                                      ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: 'Get' is a protected member of
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Base'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(Carbon::Val v) { return v.Get(); }
''';

// --- base_method_still_found.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  fn BaseGet(self: Self) -> i32 { return self.b; }
  var b: i32;
}

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  extend base: Base;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.base.b; }
  }
}

inline Cpp '''
int UseBoth(Carbon::Val v) { return v.Get() + v.BaseGet(); }
''';

// --- cpp_base.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct CppBase {
  int Get() const { return 1; }
  int Other() const { return 2; }
};
''';

interface HasGet {
  fn Get(self: Self) -> i32;
}
interface HasOwn {
  fn Own(self: Self) -> i32;
}

class Val {
  extend base: Cpp.CppBase;
  extend impl as HasGet {
    // CHECK:STDERR:        ╭─┤ cpp_base.carbon:[[@LINE+6]]:12
    // CHECK:STDERR: ->     │     fn Get(self: Self) -> i32 { return 3; }
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Get(self: Self) -> i32 { return 3; }
  }
  extend impl as HasOwn {
    // CHECK:STDERR:        ╭─┤ cpp_base.carbon:[[@LINE+6]]:12
    // CHECK:STDERR: ->     │     fn Own(self: Self) -> i32 { return 4; }
    // CHECK:STDERR:        ·            ━━━━━┳━━━━
    // CHECK:STDERR:        ·                 ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Own(self: Self) -> i32 { return 4; }
  }
}

inline Cpp '''
int UseOther(const Carbon::Val& v) { return v.Other() + v.Own(); }
int UseGet(const Carbon::Val& v) { return v.Get(); }
''';

// --- nested_extend_require.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Y {
  fn YY(self: Self) -> i32;
}
interface Z {
  extend require impls Y;
}

class Val {
  var v: i32;
  impl as Y {
    fn YY(self: Self) -> i32 { return self.v; }
  }
  extend impl as Z {}
}

inline Cpp '''
int UseYY(Carbon::Val v) { return v.YY(); }
''';

fn Run() -> i32 {
  var v: Val = {.v = 6};
  return v.YY();
}

// --- fail_todo_class_scope_alias.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  alias G = HasGet.Get;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_class_scope_alias.carbon:[[@LINE+8]]:36
// CHECK:STDERR: ->     │ int UseG(Carbon::Val v) { return v.G(); }
// CHECK:STDERR:        ·                                  ━ ┳
// CHECK:STDERR:        ·                                    ┗━━┫ error: no member named 'G' in
// CHECK:STDERR:        ·                                       ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseG(Carbon::Val v) { return v.G(); }
''';

fn Run() -> i32 {
  var v: Val = {.v = 7};
  return v.G();
}

// --- class_scope_alias_same_name.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  alias Get = HasGet.Get;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
int UseGet(Carbon::Val v) { return v.Get(); }
''';

fn Run() -> i32 {
  var v: Val = {.v = 8};
  return v.Get();
}

// --- fail_todo_generic_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class C(N: i32) {
  var v: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.v; }
  }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_generic_class.carbon:[[@LINE+8]]:39
// CHECK:STDERR: ->     │ int UseGet(Carbon::C<3> c) { return c.Get(); }
// CHECK:STDERR:        ·                                     ━ ┳
// CHECK:STDERR:        ·                                       ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                          ┃        'Carbon::Main::C<3>'
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(Carbon::C<3> c) { return c.Get(); }
''';

// --- fail_todo_generic_method.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get[T: type](self: Self, x: T) -> i32;
}

class Val {
  var v: i32;
  extend impl as HasGet {
    fn Get[T: type](self: Self, unused x: T) -> i32 { return self.v; }
  }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_generic_method.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ int UseGet(Carbon::Val v) { return v.Get(1); }
// CHECK:STDERR:        ·                                    ━ ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(Carbon::Val v) { return v.Get(1); }
''';

// --- alias_impl_declared_after_use.carbon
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
  alias Get = HasGet.Get;
}

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Derived::Get), int (Carbon::Base::*)() const>::value);
''';

impl Derived as HasGet {
  fn Get(self: Self) -> i32 { return self.base.b; }
}

inline Cpp '''
static_assert(Same<decltype(&Carbon::Derived::Get), int (Carbon::Derived::*)() const>::value);
''';

// --- fail_todo_hides_base_member.carbon
library "[[@TEST_NAME]]";
import Cpp;

// Carbon calls the function of each class's own impl. C++ cannot have it as a
// member, and does not call the one of `Base` instead.

interface HasGet {
  default fn Get(unused self: Self) -> i32 { return 1; }
}

base class Base {
  var b: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.b; }
  }
}

class DefaultFn {
  extend base: Base;
  impl as HasGet {}
}

interface Tag {}
class GenericImpl {
  extend base: Base;
  impl as Tag {}
}
impl forall [T: Tag] T as HasGet {
  fn Get(unused self: Self) -> i32 { return 2; }
}

class GenericClass(N: i32) {
  extend base: Base;
  impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 3; }
  }
}

class ImplAlias {
  extend base: Base;
  fn Other(unused self: Self) -> i32 { return 4; }
}
impl ImplAlias as HasGet {
  alias Get = ImplAlias.Other;
}

class NotYetDefined {
  extend base: Base;
}
impl NotYetDefined as HasGet;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+9]]:60
// CHECK:STDERR: ->     │ int UseDefaultFn(const Carbon::DefaultFn& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                            ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `interop with unsupported impl member that hides base class member`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseDefaultFn(const Carbon::DefaultFn& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+9]]:64
// CHECK:STDERR: ->     │ int UseGenericImpl(const Carbon::GenericImpl& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                                ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `interop with unsupported impl member that hides base class member`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGenericImpl(const Carbon::GenericImpl& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+9]]:69
// CHECK:STDERR: ->     │ int UseGenericClass(const Carbon::GenericClass<3>& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                                     ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `interop with unsupported impl member that hides base class member`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGenericClass(const Carbon::GenericClass<3>& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+9]]:60
// CHECK:STDERR: ->     │ int UseImplAlias(const Carbon::ImplAlias& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                            ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `interop with unsupported impl member that hides base class member`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseImplAlias(const Carbon::ImplAlias& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+9]]:68
// CHECK:STDERR: ->     │ int UseNotYetDefined(const Carbon::NotYetDefined& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                                    ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `interop with unsupported impl member that hides base class member`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseNotYetDefined(const Carbon::NotYetDefined& c) { return c.Get(); }
''';

impl NotYetDefined as HasGet {
  fn Get(unused self: Self) -> i32 { return 5; }
}

inline Cpp '''
int UseDefined(const Carbon::NotYetDefined& c) { return c.Get(); }
''';

// --- base_and_class_extend_calls_base.carbon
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

class Val {
  extend base: Base;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.base.b; }
  }
}

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
static_assert(Same<decltype(&Carbon::Val::Get), int (Carbon::Base::*)() const>::value);
''';

// --- fail_todo_impl_alias.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Make {
  fn Create() -> i32;
}

class Other {
  fn Create() -> i32 { return 4; }
}

class Val {
  var v: i32;
  extend impl as Make {
    alias Create = Other.Create;
  }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_impl_alias.carbon:[[@LINE+8]]:39
// CHECK:STDERR: ->     │ int UseCreate() { return Carbon::Val::Create(); }
// CHECK:STDERR:        ·                                       ┳━━━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: no member named 'Create' in
// CHECK:STDERR:        ·                                          ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseCreate() { return Carbon::Val::Create(); }
int UseOther() { return Carbon::Other::Create(); }
''';

// --- member_with_class_name.carbon
library "[[@TEST_NAME]]";
import Cpp;

// `Val` is not a constructor in C++, and does not hide the implicit ones.

interface HasVal {
  fn Val(self: Self) -> i32;
}

class Val {
  var v: i32;
  extend impl as HasVal {
    fn Val(self: Self) -> i32 { return self.v; }
  }
}

inline Cpp '''
void Construct() {
  Carbon::Val a;
  Carbon::Val b = a;
}
''';

// --- fail_todo_unmapped_type.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> {.a: i32};
}

class Val {
  var v: i32;
  extend impl as HasGet {
    // CHECK:STDERR:        ╭─┤ fail_todo_unmapped_type.carbon:[[@LINE+7]]:5
    // CHECK:STDERR: ->     │     fn Get(self: Self) -> {.a: i32} { return {.a = self.v}; }
    // CHECK:STDERR:        ·     ━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·       ┗━━┫ error: semantics TODO: `failed to map Carbon return type to C++ type`
    // CHECK:STDERR:        ·          ┃        [SemanticsTodo]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Get(self: Self) -> {.a: i32} { return {.a = self.v}; }
  }
}

// The failed export is reported once.
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_unmapped_type.carbon:[[@LINE+17]]:41
// CHECK:STDERR: ->     │ void UseTwice(const Carbon::Val& v) { v.Get(); v.Get(); }
// CHECK:STDERR:        ·                                       ━ ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·                                            ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_unmapped_type.carbon:[[@LINE+9]]:50
// CHECK:STDERR: ->     │ void UseTwice(const Carbon::Val& v) { v.Get(); v.Get(); }
// CHECK:STDERR:        ·                                                ━ ┳
// CHECK:STDERR:        ·                                                  ┗━━┫ error: no member named
// CHECK:STDERR:        ·                                                     ┃        'Get' in
// CHECK:STDERR:        ·                                                     ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·                                                     ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void UseTwice(const Carbon::Val& v) { v.Get(); v.Get(); }
''';
