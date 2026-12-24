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
// CHECK:STDERR:        ╭─┤ fail_todo_alias_of_generic_interface_function.carbon:[[@LINE+15]]:46
// CHECK:STDERR:        │   alias Get = Gen(i32).Get;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'Get' has been explicitly marked deleted here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function:
// CHECK:STDERR:        ·                                                 ┃        Carbon declares this
// CHECK:STDERR:        ·                                                 ┃        name for something that
// CHECK:STDERR:        ·                                                 ┃        is not supported in C++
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
// CHECK:STDERR:        ╭─┤ fail_todo_middle_class.carbon:[[@LINE+15]]:46
// CHECK:STDERR:        │   alias Get = Gen(i32).Get;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'Get' has been explicitly marked deleted here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function:
// CHECK:STDERR:        ·                                                 ┃        Carbon declares this
// CHECK:STDERR:        ·                                                 ┃        name for something that
// CHECK:STDERR:        ·                                                 ┃        is not supported in C++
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
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+16]]:49
// CHECK:STDERR:        │   alias Get = Gen(i32).Get;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'Get' has been explicitly marked deleted here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        Carbon declares this
// CHECK:STDERR:        ·                                                    ┃        name for something
// CHECK:STDERR:        ·                                                    ┃        that is not
// CHECK:STDERR:        ·                                                    ┃        supported in C++
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+15]]:41
// CHECK:STDERR:        │   alias Make = Gen;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'Make' has been explicitly marked deleted here
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseMake() { return Carbon::Derived::Make(); }
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: attempt to use a deleted
// CHECK:STDERR:        ·                                            ┃        function: Carbon declares
// CHECK:STDERR:        ·                                            ┃        this name for something that
// CHECK:STDERR:        ·                                            ┃        is not supported in C++
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseMake() { return Carbon::Derived::Make(); }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_base.carbon:[[@LINE+18]]:51
// CHECK:STDERR:        │   alias field = Gen;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'field' has been explicitly marked deleted here
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseField(const Carbon::Derived& d) { return d.field; }
// CHECK:STDERR:        ·                                                   ┳
// CHECK:STDERR:        ·                                                   ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                      ┃        deleted function:
// CHECK:STDERR:        ·                                                      ┃        Carbon declares
// CHECK:STDERR:        ·                                                      ┃        this name for
// CHECK:STDERR:        ·                                                      ┃        something that is
// CHECK:STDERR:        ·                                                      ┃        not supported in
// CHECK:STDERR:        ·                                                      ┃        C++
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
// CHECK:STDERR:        ╭─┤ fail_todo_let.carbon:[[@LINE+17]]:49
// CHECK:STDERR:        │   let Get: i32 = 5;
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        Carbon declares this
// CHECK:STDERR:        ·                                                    ┃        name for something
// CHECK:STDERR:        ·                                                    ┃        that is not
// CHECK:STDERR:        ·                                                    ┃        supported in C++
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_let.carbon:[[@LINE+16]]:42
// CHECK:STDERR:        │   let Other: i32 = 6;
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ 'Other' has been explicitly marked deleted here
// CHECK:STDERR:        ·               │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseOther() { return Carbon::Derived::Other; }
// CHECK:STDERR:        ·                                          ┳
// CHECK:STDERR:        ·                                          ┗━━┫ error: attempt to use a deleted
// CHECK:STDERR:        ·                                             ┃        function: Carbon declares
// CHECK:STDERR:        ·                                             ┃        this name for something
// CHECK:STDERR:        ·                                             ┃        that is not supported in
// CHECK:STDERR:        ·                                             ┃        C++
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
// CHECK:STDERR:        │   fn Derived(unused self: Self) -> i32 { return 2; }
// CHECK:STDERR:        ·                                        ┬
// CHECK:STDERR:        ·                                        ╰──┤ member 'Derived' declared here
// CHECK:STDERR:        ·                                           │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Derived(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: cannot refer to type
// CHECK:STDERR:        ·                                                 ┃        member 'Derived' in
// CHECK:STDERR:        ·                                                 ┃        'const Carbon::Derived'
// CHECK:STDERR:        ·                                                 ┃        (aka 'const
// CHECK:STDERR:        ·                                                 ┃        Carbon::Main::Derived')
// CHECK:STDERR:        ·                                                 ┃        with '.'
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
// CHECK:STDERR:        ╭─┤ fail_todo_private_and_protected.carbon:[[@LINE+17]]:49
// CHECK:STDERR:        │   private alias Get = Gen(i32).Get;
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ 'Get' has been explicitly marked deleted here
// CHECK:STDERR:        ·                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        ·                                                 ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                    ┃        deleted function:
// CHECK:STDERR:        ·                                                    ┃        Carbon declares this
// CHECK:STDERR:        ·                                                    ┃        name for something
// CHECK:STDERR:        ·                                                    ┃        that is not
// CHECK:STDERR:        ·                                                    ┃        supported in C++
// CHECK:STDERR:        ·                                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_private_and_protected.carbon:[[@LINE+18]]:51
// CHECK:STDERR:        │   protected alias Other = Gen(i32).Get;
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ 'Other' has been explicitly marked deleted here
// CHECK:STDERR:        ·                      │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseOther(const Carbon::Derived& d) { return d.Other(); }
// CHECK:STDERR:        ·                                                   ┳
// CHECK:STDERR:        ·                                                   ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                      ┃        deleted function:
// CHECK:STDERR:        ·                                                      ┃        Carbon declares
// CHECK:STDERR:        ·                                                      ┃        this name for
// CHECK:STDERR:        ·                                                      ┃        something that is
// CHECK:STDERR:        ·                                                      ┃        not supported in
// CHECK:STDERR:        ·                                                      ┃        C++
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
// CHECK:STDERR:        ╭─┤ fail_todo_reported_and_used.carbon:[[@LINE+22]]:49
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                                 ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO: `interop with unsupported type` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_reported_and_used.carbon:[[@LINE+15]]:46
// CHECK:STDERR:        │   alias Get = HasGet;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'Get' has been explicitly marked deleted here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Use(const Carbon::Derived& d) { return d.Get(); }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: attempt to use a
// CHECK:STDERR:        ·                                                 ┃        deleted function:
// CHECK:STDERR:        ·                                                 ┃        Carbon declares this
// CHECK:STDERR:        ·                                                 ┃        name for something that
// CHECK:STDERR:        ·                                                 ┃        is not supported in C++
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
  // CHECK:STDERR:        │   let Limit: i32 = 5;
  // CHECK:STDERR:        ·            ┬
  // CHECK:STDERR:        ·            ╰──┤ 'Limit' has been explicitly marked deleted here
  // CHECK:STDERR:        ·               │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   static int GetLimit() { return Limit; }
  // CHECK:STDERR:        ·                                  ┳
  // CHECK:STDERR:        ·                                  ┗━━┫ error: attempt to use a deleted function:
  // CHECK:STDERR:        ·                                     ┃        Carbon declares this name for
  // CHECK:STDERR:        ·                                     ┃        something that is not supported in
  // CHECK:STDERR:        ·                                     ┃        C++
  // CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static int GetLimit() { return Limit; }
  // CHECK:STDERR:        ╭─┤ fail_todo_enclosing_scope.carbon:[[@LINE+15]]:33
  // CHECK:STDERR:        │   alias Size = Gen(i32).Get;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ 'Size' has been explicitly marked deleted here
  // CHECK:STDERR:        ·            │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   static int GetSize() { return Size(); }
  // CHECK:STDERR:        ·                                 ┳
  // CHECK:STDERR:        ·                                 ┗━━┫ error: attempt to use a deleted function:
  // CHECK:STDERR:        ·                                    ┃        Carbon declares this name for
  // CHECK:STDERR:        ·                                    ┃        something that is not supported in
  // CHECK:STDERR:        ·                                    ┃        C++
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
// CHECK:STDERR:        ╭─┤ fail_todo_second_cpp_base.carbon:[[@LINE+19]]:30
// CHECK:STDERR:        │   static const int Limit = 7;
// CHECK:STDERR:        ·                    ┬
// CHECK:STDERR:        ·                    ╰──┤ member found by ambiguous name lookup
// CHECK:STDERR:        ·                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   let Limit: i32 = 5;
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ member type 'Carbon::Main::Base::Limit' found by ambiguous name
// CHECK:STDERR:        ·               │ lookup
// CHECK:STDERR:        ·               │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseLimit() { return Two::Limit; }
// CHECK:STDERR:        ·                         ━━━━╸╻
// CHECK:STDERR:        ·                              ┗━━┫ error: member 'Limit' found in multiple base
// CHECK:STDERR:        ·                                 ┃        classes of different types
// CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseLimit() { return Two::Limit; }
// CHECK:STDERR:        ╭─┤ fail_todo_second_cpp_base.carbon:[[@LINE+18]]:29
// CHECK:STDERR:        │   static int Size();
// CHECK:STDERR:        ·              ┬
// CHECK:STDERR:        ·              ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   alias Size = Gen(i32).Get;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ member type 'Carbon::Main::Base::Size' found by ambiguous name
// CHECK:STDERR:        ·            │ lookup
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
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
// CHECK:STDERR:        ╭─┤ fail_todo_file_scope_let.carbon:[[@LINE+15]]:33
// CHECK:STDERR:        │ let Limit: i32 = 5;
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ 'Limit' has been explicitly marked deleted here
// CHECK:STDERR:        ·             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseLimit() { return Carbon::Limit; }
// CHECK:STDERR:        ·                                 ┳
// CHECK:STDERR:        ·                                 ┗━━┫ error: attempt to use a deleted function:
// CHECK:STDERR:        ·                                    ┃        Carbon declares this name for
// CHECK:STDERR:        ·                                    ┃        something that is not supported in
// CHECK:STDERR:        ·                                    ┃        C++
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
// CHECK:STDERR:        │   alias Get = Gen(i32).Get;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ candidate function has been explicitly deleted
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Use(d: Cpp.D) -> i32 { return d.Get(); }
// CHECK:STDERR:        ·                                  ┳━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: call to deleted function 'Get':
// CHECK:STDERR:        ·                                     ┃        Carbon declares this name for
// CHECK:STDERR:        ·                                     ┃        something that is not supported in
// CHECK:STDERR:        ·                                     ┃        C++
// CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(d: Cpp.D) -> i32 { return d.Get(); }

// --- fail_todo_only_types.carbon
library "[[@TEST_NAME]]";
import Cpp;

interface HasValue { let Value: type; }
class Mine {}

base class Base {
  base class Value {
    fn F() -> i32 { return 1; }
  }
}

base class Derived {
  extend base: Base;
  impl as HasValue where .Value = Mine {}
  alias Value = HasValue.Value;
}

// C++ ignores functions in these places.
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_only_types.carbon:[[@LINE+14]]:25
// CHECK:STDERR:        │   alias Value = HasValue.Value;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ forward declaration of 'Carbon::Main::Derived::Value'
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseScope() { return Carbon::Derived::Value::F(); }
// CHECK:STDERR:        ·                         ┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                         ┗━━┫ error: incomplete type
// CHECK:STDERR:        ·                            ┃        'Carbon::Main::Derived::Value' named in
// CHECK:STDERR:        ·                            ┃        nested name specifier
// CHECK:STDERR:        ·                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseScope() { return Carbon::Derived::Value::F(); }
template <typename T> int UseScopeOf() { return T::Value::F(); }
int UseInTemplate() { return UseScopeOf<Carbon::Derived>(); }
// CHECK:STDERR:        ╭─┤ fail_todo_only_types.carbon:[[@LINE+13]]:63
// CHECK:STDERR:        │   alias Value = HasValue.Value;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ forward declaration of 'Carbon::Main::Derived::Value'
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseElaborated(struct Carbon::Derived::Value* p) { return p->F(); }
// CHECK:STDERR:        ·                                                               ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: member access into incomplete type 'struct Carbon::Derived::Value'
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseElaborated(struct Carbon::Derived::Value* p) { return p->F(); }
// CHECK:STDERR:        ╭─┤ fail_todo_only_types.carbon:[[@LINE+12]]:20
// CHECK:STDERR:        │   alias Value = HasValue.Value;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ forward declaration of 'Carbon::Main::Derived::Value'
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ struct UseAsBase : Carbon::Derived::Value {};
// CHECK:STDERR:        ·                    ━━━━━━━━━━━┳━━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: base class has incomplete type
// CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct UseAsBase : Carbon::Derived::Value {};
struct UseUnqualified : Carbon::Derived {
  // CHECK:STDERR:        ╭─┤ fail_todo_only_types.carbon:[[@LINE+35]]:29
  // CHECK:STDERR:        │   alias Value = HasValue.Value;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ forward declaration of 'Carbon::Main::Derived::Value'
  // CHECK:STDERR:        ·            │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   static int Use() { return Value::F(); }
  // CHECK:STDERR:        ·                             ┳━━━━━━
  // CHECK:STDERR:        ·                             ┗━━┫ error: incomplete type
  // CHECK:STDERR:        ·                                ┃        'Carbon::Main::Derived::Value' named in
  // CHECK:STDERR:        ·                                ┃        nested name specifier
  // CHECK:STDERR:        ·                                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_only_types.carbon:[[@LINE-44]]:49
  // CHECK:STDERR:        │   alias Value = HasValue.Value;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ forward declaration of 'Carbon::Main::Derived::Value'
  // CHECK:STDERR:        ·            │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │ template <typename T> int UseScopeOf() { return T::Value::F(); }
  // CHECK:STDERR:        ·                                                 ━━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: incomplete type 'Carbon::Main::Derived::Value' named in nested name
  // CHECK:STDERR:        · ┃        specifier
  // CHECK:STDERR:        · ┃        [CppInteropParseError]
  // CHECK:STDERR:        │ int UseInTemplate() { return UseScopeOf<Carbon::Derived>(); }
  // CHECK:STDERR:        ·                              ┬
  // CHECK:STDERR:        ·                              ╰──┤ in instantiation of function template
  // CHECK:STDERR:        ·                                 │ specialization
  // CHECK:STDERR:        ·                                 │ 'UseScopeOf<Carbon::Main::Derived>' requested
  // CHECK:STDERR:        ·                                 │ here
  // CHECK:STDERR:        ·                                 │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static int Use() { return Value::F(); }
};
''';

// --- fail_todo_namespace.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
const int Limit = 7;
int Get();
struct Value { static int F(); };
''';

interface HasValue { let Value: type; }
interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

let Limit: i32 = 5;
namespace NS;
alias NS.Get = Gen(i32).Get;
alias NS.Value = HasValue.Value;

inline Cpp '''
namespace Carbon {
// CHECK:STDERR:        ╭─┤ fail_todo_namespace.carbon:[[@LINE+14]]:25
// CHECK:STDERR:        │ let Limit: i32 = 5;
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ 'Limit' has been explicitly marked deleted here
// CHECK:STDERR:        ·             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseLimit() { return Limit; }
// CHECK:STDERR:        ·                         ┳
// CHECK:STDERR:        ·                         ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                            ┃        declares this name for something that is not
// CHECK:STDERR:        ·                            ┃        supported in C++
// CHECK:STDERR:        ·                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseLimit() { return Limit; }
namespace NS {
// CHECK:STDERR:        ╭─┤ fail_todo_namespace.carbon:[[@LINE+22]]:23
// CHECK:STDERR:        │ alias NS.Get = Gen(i32).Get;
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ candidate function has been explicitly deleted
// CHECK:STDERR:        ·             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseGet() { return Get(); }
// CHECK:STDERR:        ·                       ┳━━
// CHECK:STDERR:        ·                       ┗━━┫ error: call to deleted function 'Get': Carbon
// CHECK:STDERR:        ·                          ┃        declares this name for something that is not
// CHECK:STDERR:        ·                          ┃        supported in C++
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_namespace.carbon:[[@LINE+8]]:23
// CHECK:STDERR: ->     │ int UseGet() { return Get(); }
// CHECK:STDERR:        ·                       ┳━━━━
// CHECK:STDERR:        ·                       ┗━━┫ error: cannot initialize return object of type 'int'
// CHECK:STDERR:        ·                          ┃        with an rvalue of type 'void'
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet() { return Get(); }
// CHECK:STDERR:        ╭─┤ fail_todo_namespace.carbon:[[@LINE+13]]:25
// CHECK:STDERR:        │ alias NS.Value = HasValue.Value;
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ forward declaration of 'Carbon::Main::NS::Value'
// CHECK:STDERR:        ·             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseValue() { return Value::F(); }
// CHECK:STDERR:        ·                         ┳━━━━━━
// CHECK:STDERR:        ·                         ┗━━┫ error: incomplete type 'Carbon::Main::NS::Value'
// CHECK:STDERR:        ·                            ┃        named in nested name specifier
// CHECK:STDERR:        ·                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseValue() { return Value::F(); }
}
}
// CHECK:STDERR:        ╭─┤ fail_todo_namespace.carbon:[[@LINE+15]]:37
// CHECK:STDERR:        │ let Limit: i32 = 5;
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ 'Limit' has been explicitly marked deleted here
// CHECK:STDERR:        ·             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int UseQualified() { return Carbon::Limit; }
// CHECK:STDERR:        ·                                     ┳
// CHECK:STDERR:        ·                                     ┗━━┫ error: attempt to use a deleted
// CHECK:STDERR:        ·                                        ┃        function: Carbon declares this
// CHECK:STDERR:        ·                                        ┃        name for something that is not
// CHECK:STDERR:        ·                                        ┃        supported in C++
// CHECK:STDERR:        ·                                        ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseQualified() { return Carbon::Limit; }
''';

// --- name_of_class_in_derived_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class C {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  fn C(self: Self) -> i32 { return self.n; }
}

// As in C++, the name of the class is found in the class.
inline Cpp '''
struct D : Carbon::C {
  D(int n) : C(C::Make(n)) {}
  C* AsC() { return this; }
};
''';

// --- name_of_generic_class_in_derived_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class C(T: type) {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  fn C(self: Self) -> i32 { return self.n; }
}

// The name is that of the template, too. The specializations can still be named
// after the name was looked up in them.
inline Cpp '''
template <typename T> struct D : Carbon::C<T> {
  // CHECK:STDERR:        ╭─┤ name_of_generic_class_in_derived_class.carbon:[[@LINE+37]]:39
  // CHECK:STDERR: ->     │   using Base = typename Carbon::C<T>::C;
  // CHECK:STDERR:        ·                                       ┳
  // CHECK:STDERR:        ·                                       ┗━━┫ warning: ISO C++ specifies that
  // CHECK:STDERR:        ·                                          ┃          qualified reference to 'C'
  // CHECK:STDERR:        ·                                          ┃          is a constructor name rather
  // CHECK:STDERR:        ·                                          ┃          than a type in this context,
  // CHECK:STDERR:        ·                                          ┃          despite preceding 'typename'
  // CHECK:STDERR:        ·                                          ┃          keyword
  // CHECK:STDERR:        ·                                          ┃          [CppInteropParseWarning]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ..., Carbon::C<long>* q) { return D<int>(1).n + D<long>(2).n + p->n + q->n; }
  // CHECK:STDERR:        ·                                   ┬
  // CHECK:STDERR:        ·                                   ╰──┤ in instantiation of template class
  // CHECK:STDERR:        ·                                      │ 'D<int>' requested here
  // CHECK:STDERR:        ·                                      │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ name_of_generic_class_in_derived_class.carbon:[[@LINE+19]]:39
  // CHECK:STDERR: ->     │   using Base = typename Carbon::C<T>::C;
  // CHECK:STDERR:        ·                                       ┳
  // CHECK:STDERR:        ·                                       ┗━━┫ warning: ISO C++ specifies that
  // CHECK:STDERR:        ·                                          ┃          qualified reference to 'C'
  // CHECK:STDERR:        ·                                          ┃          is a constructor name rather
  // CHECK:STDERR:        ·                                          ┃          than a type in this context,
  // CHECK:STDERR:        ·                                          ┃          despite preceding 'typename'
  // CHECK:STDERR:        ·                                          ┃          keyword
  // CHECK:STDERR:        ·                                          ┃          [CppInteropParseWarning]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ ..., Carbon::C<long>* q) { return D<int>(1).n + D<long>(2).n + p->n + q->n; }
  // CHECK:STDERR:        ·                                                 ┬
  // CHECK:STDERR:        ·                                                 ╰──┤ in instantiation of
  // CHECK:STDERR:        ·                                                    │ template class 'D<long>'
  // CHECK:STDERR:        ·                                                    │ requested here
  // CHECK:STDERR:        ·                                                    │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  using Base = typename Carbon::C<T>::C;
  D(int n) : Base(Base::Make(n)) {}
};
struct E : Carbon::C<int> {
  E(int n) : C(C::Make(n)) {}
  C<int>* AsC() { return this; }
  C<long>* other = nullptr;
};
template <typename T, typename = void> struct HasC { static constexpr bool value = false; };
template <typename T> struct HasC<T, decltype((void)&T::C)> { static constexpr bool value = true; };
static_assert(!HasC<Carbon::C<int>>::value);
static_assert(!HasC<Carbon::C<long>>::value);
int Use(Carbon::C<int>* p, Carbon::C<long>* q) { return D<int>(1).n + D<long>(2).n + p->n + q->n; }
''';

// --- fail_todo_name_of_class_through_cpp_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class C {
  var n: i32;
  fn C(self: Self) -> i32 { return self.n; }
}

inline Cpp '''
struct D : Carbon::C {};
''';

// CHECK:STDERR:        ╭─┤ fail_todo_name_of_class_through_cpp_class.carbon:[[@LINE+8]]:34
// CHECK:STDERR: ->     │ fn Use(d: Cpp.D) -> i32 { return d.C(); }
// CHECK:STDERR:        ·                                  ┳━━━━
// CHECK:STDERR:        ·                                  ┗━━┫ error: value of type `type` is not
// CHECK:STDERR:        ·                                     ┃        callable
// CHECK:STDERR:        ·                                     ┃        [CallToNonCallable]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(d: Cpp.D) -> i32 { return d.C(); }

class E {
  extend base: Cpp.D;
  // CHECK:STDERR:        ╭─┤ fail_todo_name_of_class_through_cpp_class.carbon:[[@LINE+8]]:38
  // CHECK:STDERR: ->     │   fn Use(self: Self) -> i32 { return self.C(); }
  // CHECK:STDERR:        ·                                      ┳━━━━━━━
  // CHECK:STDERR:        ·                                      ┗━━┫ error: value of type `type` is not
  // CHECK:STDERR:        ·                                         ┃        callable
  // CHECK:STDERR:        ·                                         ┃        [CallToNonCallable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Use(self: Self) -> i32 { return self.C(); }
}

// --- alias_of_cpp_member.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct CppBase {
  enum Color { Red = 1 };
  int Get() const;
  static int Overloaded();
  static char Overloaded(int);
  template <typename T> static T FunctionTemplate(T);
  template <typename T> struct ClassTemplate { static constexpr int Value = sizeof(T); };
};
''';

// C++ goes on to the base class, which has what each alias names.
base class Derived {
  extend base: Cpp.CppBase;
  alias Red = Cpp.CppBase.Red;
  alias Get = Cpp.CppBase.Get;
  alias Overloaded = Cpp.CppBase.Overloaded;
  alias FunctionTemplate = Cpp.CppBase.FunctionTemplate;
  alias ClassTemplate = Cpp.CppBase.ClassTemplate;
}

inline Cpp '''
struct CppDerived : Carbon::Derived {
  int UseGet() const { return Get(); }
  static_assert(Red == 1);
};
static_assert(Carbon::Derived::Red == 1);
static_assert(sizeof(Carbon::Derived::Overloaded(0)) == 1);
static_assert(sizeof(Carbon::Derived::FunctionTemplate('a')) == 1);
static_assert(Carbon::Derived::ClassTemplate<char>::Value == 1);

template <typename T, typename = void> struct HasGet { static constexpr bool value = false; };
template <typename T> struct HasGet<T, decltype((void)&T::Get)> { static constexpr bool value = true; };
static_assert(HasGet<Carbon::Derived>::value);
''';

// --- alias_of_cpp_name_in_library.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
enum Color { Red = 1 };
template <typename T> struct ClassTemplate { static constexpr int Value = sizeof(T); };
''';

alias Red = Cpp.Red;
alias ClassTemplate = Cpp.ClassTemplate;
alias Again = ClassTemplate;

inline Cpp '''
namespace Carbon {
static_assert(Red == 1);
static_assert(ClassTemplate<char>::Value == 1);
template <typename T> struct Again {};
}
''';

// --- alias_of_cpp_function.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
int Function();
char Overloaded();
int Overloaded(int);
template <typename T> T FunctionTemplate(T);
''';

alias Function = Cpp.Function;
alias Overloaded = Cpp.Overloaded;
alias FunctionTemplate = Cpp.FunctionTemplate;

inline Cpp '''
namespace Carbon {
int Use() { return Function(); }
static_assert(sizeof(Overloaded()) == 1);
static_assert(sizeof(FunctionTemplate('a')) == 1);
}
''';

// --- alias_of_field.carbon
library "[[@TEST_NAME]]";

base class Base {
  var field: i32;
}
base class Derived {
  extend base: Base;
  alias field = Base.field;
}

// --- import_alias_of_field.carbon
library "[[@TEST_NAME]]";
import Cpp;
import library "alias_of_field";

inline Cpp '''
int Use(const Carbon::Derived& d) { return d.field; }
''';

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
