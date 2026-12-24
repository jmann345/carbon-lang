// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/member_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/member_class.carbon

// --- enclosing_class_not_exported.carbon
library "[[@TEST_NAME]]";
import Cpp;

// A tuple has no C++ type, so C++ cannot have `Outer`.
class Outer {
  var pair: (i32, i32);
  class Inner {
    var i: i32;
    fn Get(self: Self) -> i32 { return self.i; }
    fn Three() -> i32 { return 3; }
    class Deep {
      var d: i32;
    }
  }
}

fn Find() -> Outer.Inner*;
fn Take(p: Outer.Inner*) -> i32 { return p->i; }
fn TakeDeep(p: Outer.Inner.Deep*) -> i32 { return p->d; }

// C++ only names the member classes here, and doesn't look into them.
inline Cpp '''
int Use() { return Carbon::Take(Carbon::Find()); }
using TakeDeep = decltype(&Carbon::TakeDeep);
''';

// --- fail_member_class_by_value.carbon
library "[[@TEST_NAME]]";
import Cpp;

// A tuple has no C++ type, so C++ cannot have `Outer`.
class Outer {
  // CHECK:STDERR:        ╭─┤ fail_member_class_by_value.carbon:[[@LINE+7]]:7
  // CHECK:STDERR: ->     │   var pair: (i32, i32);
  // CHECK:STDERR:        ·       ━━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `failed to map Carbon type to C++`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var pair: (i32, i32);
  class Inner { var i: i32; }
}
fn Make(i: i32) -> Outer.Inner { return {.i = i}; }

// C++ defines `Outer` before `Inner`.
inline Cpp '''
int Use() { return Carbon::Make(1).i; }
''';

// --- fail_use_of_enclosing_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

// A tuple has no C++ type, so C++ cannot have `Outer`.
class Outer {
  // CHECK:STDERR:        ╭─┤ fail_use_of_enclosing_class.carbon:[[@LINE+7]]:7
  // CHECK:STDERR: ->     │   var pair: (i32, i32);
  // CHECK:STDERR:        ·       ━━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `failed to map Carbon type to C++`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var pair: (i32, i32);
  class Inner {
    var i: i32;
    fn Get(self: Self) -> i32 { return self.i; }
    fn Three() -> i32 { return 3; }
    class Deep {
      var d: i32;
    }
  }
}

fn Take(p: Outer.Inner*) -> i32 { return p->i; }

// C++ looks into `Outer` to find `Inner`.
inline Cpp '''
int Use(Carbon::Outer::Inner* _Nonnull p) { return Carbon::Take(p); }
''';

// --- enclosing_class_exported_later.carbon
library "[[@TEST_NAME]]";
import Cpp;

class Outer {
  var a: i64;
  class Inner {
    var i: i32;
    var up: Outer*;
  }
  var inner: Inner;
}
fn Take(p: Outer.Inner*) -> i32 { return p->i; }

inline Cpp '''
template <typename T, typename U> struct Same { static constexpr bool value = false; };
template <typename T> struct Same<T, T> { static constexpr bool value = true; };
// CHECK:STDERR:        ╭─┤ enclosing_class_exported_later.carbon:[[@LINE+20]]:36
// CHECK:STDERR: ->     │ template <typename T> T Param(int (*)(T* _Nonnull));
// CHECK:STDERR:        ·                                    ╻╷
// CHECK:STDERR:        ·                                    ┗━━━┫ warning: pointer is missing a
// CHECK:STDERR:        ·                                    ││  ┃          nullability type specifier
// CHECK:STDERR:        ·                                    ││  ┃          (_Nonnull, _Nullable, or
// CHECK:STDERR:        ·                                    ││  ┃          _Null_unspecified)
// CHECK:STDERR:        ·                                    ││  ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ·                                    ╰─────┤ insert '_Nullable' if the pointer may
// CHECK:STDERR:        ·                                    ││    │ be null
// CHECK:STDERR:        ·                                    ││    │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                    ╰───────┤ insert '_Nonnull' if the pointer
// CHECK:STDERR:        ·                                     │      │ should never be null
// CHECK:STDERR:        ·                                     │      │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                     ╰────────┤ insert `_Nullable` here
// CHECK:STDERR:        ·                                     │        │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ·                                     ╰──────────┤ insert `_Nonnull` here
// CHECK:STDERR:        ·                                                │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <typename T> T Param(int (*)(T* _Nonnull));
using Inner = decltype(Param(&Carbon::Take));
static_assert(sizeof(Inner) == 16);
static_assert(Same<Inner, Carbon::Outer::Inner>::value);
int Use(Carbon::Outer& outer) { return Carbon::Take(&outer.inner) + outer.inner.up->inner.i; }
''';

// --- generic_member_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

class Outer {
  class Box(T: type) {
    var value: T;
  }
  private class Hidden(T: type) {
    var value: T;
  }
}
fn Take(p: Outer.Box(i32)*) -> i32 { return p->value; }

inline Cpp '''
int Use(Carbon::Outer::Box<int>* _Nonnull p) { return Carbon::Take(p) + p->value; }
template <typename T, typename = void> struct HasHidden { static constexpr bool value = false; };
template <typename T> struct HasHidden<T, decltype((void)sizeof(typename T::template Hidden<int>))> { static constexpr bool value = true; };
static_assert(!HasHidden<Carbon::Outer>::value);
''';

// --- fail_todo_member_of_generic_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

class Outer(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_todo_member_of_generic_class.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   class Inner {
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: semantics TODO: `interop with class nested in generic class`
  // CHECK:STDERR:        ·            ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class Inner {
    var value: T;
  }
}
// CHECK:STDERR:        ╭─┤ fail_todo_member_of_generic_class.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn Take(p: Outer(i32).Inner*) -> i32 { return p->value; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Take(p: Outer(i32).Inner*) -> i32 { return p->value; }

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_member_of_generic_class.carbon:[[@LINE+8]]:36
// CHECK:STDERR: ->     │ using TakeType = decltype(&Carbon::Take);
// CHECK:STDERR:        ·                                    ┳━━━
// CHECK:STDERR:        ·                                    ┗━━┫ error: no member named 'Take' in
// CHECK:STDERR:        ·                                       ┃        namespace 'Carbon'
// CHECK:STDERR:        ·                                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
using TakeType = decltype(&Carbon::Take);
''';
