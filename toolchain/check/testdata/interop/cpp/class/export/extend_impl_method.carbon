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

// --- other_names_through_adapter.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {
  let Elt: type;
  let Size: i32;
  fn Get(self: Self) -> i32;
}

class Adapted {
  let Max: i32 = 5;
  protected let Min: i32 = 1;
  alias Int = i32;
  var v: i32;
  fn Method(self: Self) -> i32 { return self.v; }
}

base class Adapter {
  extend adapt Adapted;
  extend impl as HasGet where .Elt = i32 and .Size = 3 {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
}

// Only the function of the interface is a member in C++.
inline Cpp '''
struct Elt { int code; };
template <typename T, typename = void> struct HasAny { static constexpr bool value = false; };
template <typename T> struct HasAny<T, decltype((void)T::Max)> { static constexpr bool value = true; };
template <typename T> struct HasAny<T, decltype((void)&T::Min)> { static constexpr bool value = true; };
template <typename T> struct HasAny<T, decltype((void)&T::Method)> { static constexpr bool value = true; };
template <typename T> struct HasAny<T, decltype((void)T::Size)> { static constexpr bool value = true; };
template <typename T> struct HasAny<T, decltype((void)typename T::Int())> { static constexpr bool value = true; };
template <typename T> struct HasAny<T, decltype((void)typename T::Elt())> { static constexpr bool value = true; };
static_assert(!HasAny<Carbon::Adapter>::value);
struct Derived : Carbon::Adapter {
  Elt Make() const { return {Get()}; }
};
int Use(const Derived& d) { return d.Make().code; }
''';

// --- cpp_types_def.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct Point { int x; };
Point* _Nonnull MakePoint();
''';

interface Holds(T: type) {
  fn Get(self: Self) -> T;
}
interface HasScale {
  fn Scale(self: Self, p: Cpp.Point*) -> Cpp.Point*;
}

class Val {
  var v: i32;
  extend impl as Holds(Cpp.Point*) {
    fn Get(unused self: Self) -> Cpp.Point* { return Cpp.MakePoint(); }
  }
  extend impl as HasScale {
    fn Scale(unused self: Self, p: Cpp.Point*) -> Cpp.Point* { return p; }
  }
}

// --- cpp_types_use.carbon
library "[[@TEST_NAME]]";
import Cpp;
import library "cpp_types_def";

// The interfaces use a C++ type that is not declared here, which C++ does not
// need for a name that they do not have.
inline Cpp '''
template <typename T, typename = void> struct HasMissing { static constexpr bool value = false; };
template <typename T> struct HasMissing<T, decltype((void)&T::Missing)> { static constexpr bool value = true; };
static_assert(!HasMissing<Carbon::Val>::value);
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

// The class and its base class both take the member from the `default fn`.
base class TwoLevels {
  extend base: Base;
  impl as HasGet {}
}
base class Leaf {
  extend base: TwoLevels;
  impl as HasGet {}
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+21]]:57
// CHECK:STDERR:        │ class DefaultFn {
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseDefaultFn(const Carbon::DefaultFn& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                         ┳
// CHECK:STDERR:        ·                                                         ┗━━┫ error: attempt to
// CHECK:STDERR:        ·                                                            ┃        use a
// CHECK:STDERR:        ·                                                            ┃        deleted
// CHECK:STDERR:        ·                                                            ┃        function:
// CHECK:STDERR:        ·                                                            ┃        Carbon calls
// CHECK:STDERR:        ·                                                            ┃        a function
// CHECK:STDERR:        ·                                                            ┃        of an `impl`
// CHECK:STDERR:        ·                                                            ┃        that is not
// CHECK:STDERR:        ·                                                            ┃        supported in
// CHECK:STDERR:        ·                                                            ┃        C++
// CHECK:STDERR:        ·                                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseDefaultFn(const Carbon::DefaultFn& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+14]]:61
// CHECK:STDERR:        │ class GenericImpl {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                      │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGenericImpl(const Carbon::GenericImpl& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                             ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: attempt to use a deleted function: Carbon calls a function of an `impl`
// CHECK:STDERR:        · ┃        that is not supported in C++
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGenericImpl(const Carbon::GenericImpl& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+14]]:66
// CHECK:STDERR:        │ class GenericClass(N: i32) {
// CHECK:STDERR:        ·                            ┬
// CHECK:STDERR:        ·                            ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                               │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGenericClass(const Carbon::GenericClass<3>& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                                  ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: attempt to use a deleted function: Carbon calls a function of an `impl`
// CHECK:STDERR:        · ┃        that is not supported in C++
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGenericClass(const Carbon::GenericClass<3>& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+21]]:57
// CHECK:STDERR:        │ class ImplAlias {
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseImplAlias(const Carbon::ImplAlias& c) { return c.Get(); }
// CHECK:STDERR:        ·                                                         ┳
// CHECK:STDERR:        ·                                                         ┗━━┫ error: attempt to
// CHECK:STDERR:        ·                                                            ┃        use a
// CHECK:STDERR:        ·                                                            ┃        deleted
// CHECK:STDERR:        ·                                                            ┃        function:
// CHECK:STDERR:        ·                                                            ┃        Carbon calls
// CHECK:STDERR:        ·                                                            ┃        a function
// CHECK:STDERR:        ·                                                            ┃        of an `impl`
// CHECK:STDERR:        ·                                                            ┃        that is not
// CHECK:STDERR:        ·                                                            ┃        supported in
// CHECK:STDERR:        ·                                                            ┃        C++
// CHECK:STDERR:        ·                                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseImplAlias(const Carbon::ImplAlias& c) { return c.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_hides_base_member.carbon:[[@LINE+17]]:47
// CHECK:STDERR:        │ base class Leaf {
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseLeaf(const Carbon::Leaf& c) { return c.Get(); }
// CHECK:STDERR:        ·                                               ┳
// CHECK:STDERR:        ·                                               ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                  ┃        deleted function:
// CHECK:STDERR:        ·                                                  ┃        Carbon calls a
// CHECK:STDERR:        ·                                                  ┃        function of an `impl`
// CHECK:STDERR:        ·                                                  ┃        that is not supported
// CHECK:STDERR:        ·                                                  ┃        in C++
// CHECK:STDERR:        ·                                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseLeaf(const Carbon::Leaf& c) { return c.Get(); }

// Only a use of the member is an error.
struct Hides : Carbon::Leaf { int Get() const { return 5; } };
int UseHides(const Hides& c) { return c.Get(); }
''';

// --- impl_defined_after_use.carbon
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

// --- fail_later_impl_changes_use.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Tag {}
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
  impl as Tag {}
}
impl forall [T: Tag] T as HasGet {
  fn Get(unused self: Self) -> i32 { return 1; }
}

// The use of the impl is in C++.
inline Cpp '''
int UseGet(const Carbon::Derived& d) {
  // CHECK:STDERR:        ╭─┤ fail_later_impl_changes_use.carbon:[[@LINE+31]]:12
  // CHECK:STDERR:        │ class Derived {
  // CHECK:STDERR:        ·               ┬
  // CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
  // CHECK:STDERR:        ·                  │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d.Get();
  // CHECK:STDERR:        ·            ┳
  // CHECK:STDERR:        ·            ┗━━┫ error: attempt to use a deleted function: Carbon calls a
  // CHECK:STDERR:        ·               ┃        function of an `impl` that is not supported in C++
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_later_impl_changes_use.carbon:[[@LINE+18]]:15
  // CHECK:STDERR:        │ impl forall [T: Tag] T as HasGet {
  // CHECK:STDERR:        · ─────────────────┬────────────────
  // CHECK:STDERR:        ·                  ╰──┤ the use had selected the `impl` here
  // CHECK:STDERR:        ·                     │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d.Get();
  // CHECK:STDERR:        ·               ┳
  // CHECK:STDERR:        ·               ┗━━┫ error: found `impl` that would change the result of an
  // CHECK:STDERR:        ·                  ┃        earlier use of `Derived as HasGet`
  // CHECK:STDERR:        ·                  ┃        [PoisonedImplLookupConcreteResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl Derived as HasGet {
  // CHECK:STDERR:        · ────────────┬───────────
  // CHECK:STDERR:        ·             ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·                │ [PoisonedImplLookupConcreteResultNoteBadImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d.Get();
}
''';

impl Derived as HasGet {
  fn Get(self: Self) -> i32 { return self.base.b; }
}

// --- cpp_base_unsupported_members.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct Top { int x; };
struct Mid : Top {
  int x;
  int bits : 7;
  long double real;
  volatile int port;
  int Mid::* member;
  using Real = long double;
  static constexpr long double Pi = 3.0L;
 private:
  long double Get;
};
''';

interface HasGet {
  fn Get(self: Self) -> i32;
}

base class Between {
  extend base: Cpp.Mid;
}

class Val {
  extend base: Between;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.x; }
  }
}

// C++ finds the members of its own base class, also those that Carbon does not
// support. A private one does not hide the member of the interface.
inline Cpp '''
template <typename T> int UseTemplate(T& t) {
  typename T::Real r = t.real + T::Pi;
  return t.bits + t.port + t.*t.member + t.Top::x + t.Mid::x + static_cast<int>(r);
}
int Use(Carbon::Val& v) {
  v.bits = 5;
  Carbon::Val::Real r = v.real + Carbon::Val::Pi;
  return v.bits + v.port + v.*v.member + v.Top::x + v.Mid::x + static_cast<int>(r) + v.Get();
}
''';

fn CallTemplate(v: Val*) -> i32 {
  return Cpp.UseTemplate(ref *v);
}

// --- fail_cpp_base_ambiguous.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct A { int Get() const; };
struct B { int Get() const; };
struct Both : A, B {};
''';

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  extend base: Cpp.Both;
  extend impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 1; }
  }
}

inline Cpp '''
int UseA(const Carbon::Val& v) { return v.A::Get(); }
// CHECK:STDERR:        ╭─┤ fail_cpp_base_ambiguous.carbon:[[@LINE+16]]:45
// CHECK:STDERR:        │ struct A { int Get() const; };
// CHECK:STDERR:        ·                ┬
// CHECK:STDERR:        ·                ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
// CHECK:STDERR:        │ struct B { int Get() const; };
// CHECK:STDERR:        ·                ┬
// CHECK:STDERR:        ·                ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Val& v) { return v.Get(); }
// CHECK:STDERR:        ·                                             ┳
// CHECK:STDERR:        ·                                             ┗━━┫ error: member 'Get' found in
// CHECK:STDERR:        ·                                                ┃        multiple base classes of
// CHECK:STDERR:        ·                                                ┃        different types
// CHECK:STDERR:        ·                                                ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Val& v) { return v.Get(); }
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
