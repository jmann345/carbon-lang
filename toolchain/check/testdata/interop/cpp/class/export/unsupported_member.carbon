// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/unsupported_member.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/unsupported_member.carbon

// --- fail_todo_alias_of_generic_interface_function.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

class Derived {
  extend base: Base;
  impl as Gen(i32) {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
  alias Get = Gen(i32).Get;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_alias_of_generic_interface_function.carbon:[[@LINE+17]]:46
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function: the
// CHECK:STDERR:        ·                                                 ┃        Carbon class declares
// CHECK:STDERR:        ·                                                 ┃        this name for something
// CHECK:STDERR:        ·                                                 ┃        that is not supported
// CHECK:STDERR:        ·                                                 ┃        in C++
// CHECK:STDERR:        ·                                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Use(const Carbon::Derived& d) { return d.Get(); }
''';

// --- fail_todo_middle_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

base class Middle {
  extend base: Base;
  impl as Gen(i32) {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
  alias Get = Gen(i32).Get;
}

class Derived {
  extend base: Middle;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_middle_class.carbon:[[@LINE+17]]:46
// CHECK:STDERR:        │ base class Middle {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                      │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function: the
// CHECK:STDERR:        ·                                                 ┃        Carbon class declares
// CHECK:STDERR:        ·                                                 ┃        this name for something
// CHECK:STDERR:        ·                                                 ┃        that is not supported
// CHECK:STDERR:        ·                                                 ┃        in C++
// CHECK:STDERR:        ·                                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Use(const Carbon::Derived& d) { return d.Get(); }
''';

// --- lookup_reports_nothing.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

base class Derived {
  extend base: Base;
  impl as Gen(i32) {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
  alias Get = Gen(i32).Get;
}

// The member of `Base` is not a member of `Derived`, but it can still be named.
inline Cpp '''
template <typename T, typename = void> struct CanGet { static constexpr bool value = false; };
template <typename T> struct CanGet<T, decltype((void)&T::Get)> { static constexpr bool value = true; };
static_assert(CanGet<Carbon::Base>::value);
static_assert(!CanGet<Carbon::Derived>::value);
struct D : Carbon::Derived { int Get(int x) const { return x; } };
int Use(const D& d) { return d.Get(1) + d.Carbon::Base::Get(); }
''';

// --- fail_todo_cpp_base.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct Deep {
  int Get() const { return 1; }
  static int Make() { return 1; }
  using Value = int;
  int field;
};
struct CppBase : Deep { int c; };
''';

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

class Derived {
  extend base: Cpp.CppBase;
  alias Get = Gen(i32).Get;
  alias Make = Gen;
  alias Value = Gen;
  alias field = Gen;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+18]]:49
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        the Carbon class
// CHECK:STDERR:        ·                                                    ┃        declares this name
// CHECK:STDERR:        ·                                                    ┃        for something that
// CHECK:STDERR:        ·                                                    ┃        is not supported in
// CHECK:STDERR:        ·                                                    ┃        C++
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+16]]:41
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Make' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseMake() { return Carbon::Derived::Make(); }
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: attempt to use a deleted
// CHECK:STDERR:        ·                                            ┃        function: the Carbon class
// CHECK:STDERR:        ·                                            ┃        declares this name for
// CHECK:STDERR:        ·                                            ┃        something that is not
// CHECK:STDERR:        ·                                            ┃        supported in C++
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseMake() { return Carbon::Derived::Make(); }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+18]]:51
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'field' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseField(const Carbon::Derived& d) { return d.field; }
// CHECK:STDERR:        ·                                                   ┳
// CHECK:STDERR:        ·                                                   ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                      ┃        deleted function:
// CHECK:STDERR:        ·                                                      ┃        the Carbon class
// CHECK:STDERR:        ·                                                      ┃        declares this name
// CHECK:STDERR:        ·                                                      ┃        for something that
// CHECK:STDERR:        ·                                                      ┃        is not supported
// CHECK:STDERR:        ·                                                      ┃        in C++
// CHECK:STDERR:        ·                                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseField(const Carbon::Derived& d) { return d.field; }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+7]]:18
// CHECK:STDERR: ->     │ Carbon::Derived::Value UseValue();
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━╸╻
// CHECK:STDERR:        ·                  ┗━━┫ error: no type named 'Value' in 'Carbon::Main::Derived'
// CHECK:STDERR:        ·                     ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Derived::Value UseValue();
''';

// --- fail_todo_let.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

class Derived {
  extend base: Base;
  let Get: i32 = 5;
  let Other: i32 = 6;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_let.carbon:[[@LINE+18]]:49
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        the Carbon class
// CHECK:STDERR:        ·                                                    ┃        declares this name
// CHECK:STDERR:        ·                                                    ┃        for something that
// CHECK:STDERR:        ·                                                    ┃        is not supported in
// CHECK:STDERR:        ·                                                    ┃        C++
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_let.carbon:[[@LINE+16]]:42
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Other' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseOther() { return Carbon::Derived::Other; }
// CHECK:STDERR:        ·                                          ┳
// CHECK:STDERR:        ·                                          ┗━━┫ error: attempt to use a deleted
// CHECK:STDERR:        ·                                             ┃        function: the Carbon class
// CHECK:STDERR:        ·                                             ┃        declares this name for
// CHECK:STDERR:        ·                                             ┃        something that is not
// CHECK:STDERR:        ·                                             ┃        supported in C++
// CHECK:STDERR:        ·                                             ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseOther() { return Carbon::Derived::Other; }
''';

// --- fail_todo_name_of_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  var b: i32;
  fn Derived(self: Self) -> i32 { return self.b; }
}

class Derived {
  extend base: Base;
  fn Derived(unused self: Self) -> i32 { return 2; }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_name_of_class.carbon:[[@LINE+17]]:46
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Derived' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Derived(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function: the
// CHECK:STDERR:        ·                                                 ┃        Carbon class declares
// CHECK:STDERR:        ·                                                 ┃        this name for something
// CHECK:STDERR:        ·                                                 ┃        that is not supported
// CHECK:STDERR:        ·                                                 ┃        in C++
// CHECK:STDERR:        ·                                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Use(const Carbon::Derived& d) { return d.Derived(); }
''';

// --- fail_todo_private_and_protected.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
  fn Other(self: Self) -> i32 { return self.b; }
}

base class Derived {
  extend base: Base;
  private alias Get = Gen(i32).Get;
  protected alias Other = Gen(i32).Get;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_private_and_protected.carbon:[[@LINE+18]]:49
// CHECK:STDERR:        │ base class Derived {
// CHECK:STDERR:        ·                    ┬
// CHECK:STDERR:        ·                    ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        the Carbon class
// CHECK:STDERR:        ·                                                    ┃        declares this name
// CHECK:STDERR:        ·                                                    ┃        for something that
// CHECK:STDERR:        ·                                                    ┃        is not supported in
// CHECK:STDERR:        ·                                                    ┃        C++
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_private_and_protected.carbon:[[@LINE+18]]:51
// CHECK:STDERR:        │ base class Derived {
// CHECK:STDERR:        ·                    ┬
// CHECK:STDERR:        ·                    ╰──┤ 'Other' has been explicitly marked deleted here
// CHECK:STDERR:        ·                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseOther(const Carbon::Derived& d) { return d.Other(); }
// CHECK:STDERR:        ·                                                   ┳
// CHECK:STDERR:        ·                                                   ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                      ┃        deleted function:
// CHECK:STDERR:        ·                                                      ┃        the Carbon class
// CHECK:STDERR:        ·                                                      ┃        declares this name
// CHECK:STDERR:        ·                                                      ┃        for something that
// CHECK:STDERR:        ·                                                      ┃        is not supported
// CHECK:STDERR:        ·                                                      ┃        in C++
// CHECK:STDERR:        ·                                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseOther(const Carbon::Derived& d) { return d.Other(); }
''';

// --- fail_todo_reported_once.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

class Derived {
  extend base: Base;
  // The export of this reports an error itself.
  alias Get = HasGet;
}

// So does a lookup that is not a use.
inline Cpp '''
template <typename T, typename = void> struct CanGet { static constexpr bool value = false; };
template <typename T> struct CanGet<T, decltype((void)&T::Get)> { static constexpr bool value = true; };
// CHECK:STDERR:        ╭─┤ fail_todo_reported_once.carbon:[[@LINE+7]]:16
// CHECK:STDERR: ->     │ static_assert(!CanGet<Carbon::Derived>::value);
// CHECK:STDERR:        ·                ┳
// CHECK:STDERR:        ·                ┗━━┫ error: semantics TODO: `interop with unsupported type`
// CHECK:STDERR:        ·                   ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!CanGet<Carbon::Derived>::value);
''';

// --- fail_todo_reported_and_used.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasGet {}

class Derived {
  alias Get = HasGet;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_reported_and_used.carbon:[[@LINE+24]]:49
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO: `interop with unsupported type` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_reported_and_used.carbon:[[@LINE+17]]:46
// CHECK:STDERR:        │ class Derived {
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function: the
// CHECK:STDERR:        ·                                                 ┃        Carbon class declares
// CHECK:STDERR:        ·                                                 ┃        this name for something
// CHECK:STDERR:        ·                                                 ┃        that is not supported
// CHECK:STDERR:        ·                                                 ┃        in C++
// CHECK:STDERR:        ·                                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Use(const Carbon::Derived& d) { return d.Get(); }
''';

// --- fail_todo_enclosing_scope.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

inline Cpp '''
const int Limit = 7;
int Size();
''';

base class Base {
  let Limit: i32 = 5;
  alias Size = Gen(i32).Get;
}

// The names of the class hide those of the enclosing scopes too.
inline Cpp '''
struct Derived : Carbon::Base {
  // CHECK:STDERR:        ╭─┤ fail_todo_enclosing_scope.carbon:[[@LINE+15]]:34
  // CHECK:STDERR:        │ base class Base {
  // CHECK:STDERR:        ·                 ┬
  // CHECK:STDERR:        ·                 ╰──┤ 'Limit' has been explicitly marked deleted here
  // CHECK:STDERR:        ·                    │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   static int GetLimit() { return Limit; }
  // CHECK:STDERR:        ·                                  ┳
  // CHECK:STDERR:        ·                                  ┗━━┫ error: attempt to use a deleted function:
  // CHECK:STDERR:        ·                                     ┃        the Carbon class declares this name
  // CHECK:STDERR:        ·                                     ┃        for something that is not supported
  // CHECK:STDERR:        ·                                     ┃        in C++
  // CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static int GetLimit() { return Limit; }
  // CHECK:STDERR:        ╭─┤ fail_todo_enclosing_scope.carbon:[[@LINE+15]]:33
  // CHECK:STDERR:        │ base class Base {
  // CHECK:STDERR:        ·                 ┬
  // CHECK:STDERR:        ·                 ╰──┤ 'Size' has been explicitly marked deleted here
  // CHECK:STDERR:        ·                    │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   static int GetSize() { return Size(); }
  // CHECK:STDERR:        ·                                 ┳
  // CHECK:STDERR:        ·                                 ┗━━┫ error: attempt to use a deleted function:
  // CHECK:STDERR:        ·                                    ┃        the Carbon class declares this name
  // CHECK:STDERR:        ·                                    ┃        for something that is not supported
  // CHECK:STDERR:        ·                                    ┃        in C++
  // CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static int GetSize() { return Size(); }
};
''';

// --- fail_todo_second_cpp_base.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

inline Cpp '''
struct Other {
  static const int Limit = 7;
  static int Size();
};
''';

base class Base {
  let Limit: i32 = 5;
  alias Size = Gen(i32).Get;
}

// The name is ambiguous, as for every member that both bases have.
inline Cpp '''
struct Two : Carbon::Base, Other {};
// CHECK:STDERR:        ╭─┤ fail_todo_second_cpp_base.carbon:[[@LINE+17]]:30
// CHECK:STDERR:        │   static const int Limit = 7;
// CHECK:STDERR:        ·                    ┬
// CHECK:STDERR:        ·                    ╰──┤ member found by ambiguous name lookup
// CHECK:STDERR:        ·                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ base class Base {
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseLimit() { return Two::Limit; }
// CHECK:STDERR:        ·                         ━━━━╸╻
// CHECK:STDERR:        ·                              ┗━━┫ error: member 'Limit' found in multiple base
// CHECK:STDERR:        ·                                 ┃        classes of different types
// CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseLimit() { return Two::Limit; }
// CHECK:STDERR:        ╭─┤ fail_todo_second_cpp_base.carbon:[[@LINE+16]]:29
// CHECK:STDERR:        │   static int Size();
// CHECK:STDERR:        ·              ┬
// CHECK:STDERR:        ·              ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ base class Base {
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseSize() { return Two::Size(); }
// CHECK:STDERR:        ·                        ━━━━╸╻
// CHECK:STDERR:        ·                             ┗━━┫ error: member 'Size' found in multiple base
// CHECK:STDERR:        ·                                ┃        classes of different types
// CHECK:STDERR:        ·                                ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseSize() { return Two::Size(); }
''';

// --- fail_todo_file_scope_let.carbon
library "[[@TEST_NAME]]";
import Cpp;

let Limit: i32 = 5;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_file_scope_let.carbon:[[@LINE+8]]:33
// CHECK:STDERR: ->     │ int UseLimit() { return Carbon::Limit; }
// CHECK:STDERR:        ·                                 ┳━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: no member named 'Limit' in namespace
// CHECK:STDERR:        ·                                    ┃        'Carbon'
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseLimit() { return Carbon::Limit; }
''';

// --- fail_todo_carbon_through_cpp_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

base class Derived {
  extend base: Base;
  impl as Gen(i32) {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
  alias Get = Gen(i32).Get;
}

inline Cpp '''
struct D : Carbon::Derived {};
''';

// CHECK:STDERR:        ╭─┤ fail_todo_carbon_through_cpp_class.carbon:[[@LINE+15]]:34
// CHECK:STDERR:        │ base class Derived {
// CHECK:STDERR:        ·                    ┬
// CHECK:STDERR:        ·                    ╰──┤ candidate function has been explicitly deleted
// CHECK:STDERR:        ·                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Use(d: Cpp.D) -> i32 { return d.Get(); }
// CHECK:STDERR:        ·                                  ┳━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: call to deleted function 'Get': the
// CHECK:STDERR:        ·                                     ┃        Carbon class declares this name for
// CHECK:STDERR:        ·                                     ┃        something that is not supported in
// CHECK:STDERR:        ·                                     ┃        C++
// CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(d: Cpp.D) -> i32 { return d.Get(); }

// --- detect_unsupported.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

class Derived {
  extend base: Base;
  alias Missing = Gen;
}

inline Cpp '''
template <typename T, typename = void> struct HasMissing { static constexpr bool value = false; };
template <typename T> struct HasMissing<T, decltype((void)&T::Missing)> { static constexpr bool value = true; };
static_assert(!HasMissing<Carbon::Derived>::value);
int Use(const Carbon::Derived& d) { return d.Get(); }
''';
