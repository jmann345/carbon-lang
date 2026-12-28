// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/destructor_during_completion.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/destructor_during_completion.carbon

// C++ completes a Carbon class wherever something asks about it. A field of these
// classes asks about the class in turn, for its destructor. No order of the two is
// an error.

// --- owner.h
template <class T> T& Lval() noexcept;
template <class T, class = void> struct HasClose {
  static constexpr bool value = false;
};
template <class T> struct HasClose<T, decltype(Lval<T>().Close())> {
  static constexpr bool value = true;
};

template <class T> struct Owner {
  T* _Nonnull p;
  Owner();
  ~Owner() noexcept(!HasClose<T>::value) {
    static_assert(HasClose<T>::value);
    p->Close();
  }
};

// --- evaluated.carbon
library "[[@TEST_NAME]]";
import Cpp library "owner.h";

class C {
  var c: Cpp.Owner(C);
  fn Close(unused ref self) {}
}

inline Cpp '''
void Delete(Carbon::C* _Nonnull c) { delete c; }
''';

// --- unevaluated.carbon
library "[[@TEST_NAME]]";
import Cpp library "owner.h";

class C {
  var c: Cpp.Owner(C);
  fn Close(unused ref self) {}
}

inline Cpp '''
static_assert(noexcept(Lval<Carbon::C>().c));
void Delete(Carbon::C* _Nonnull c) { delete c; }
''';

// --- destroyed_in_carbon.carbon
library "[[@TEST_NAME]]";
import Cpp library "owner.h";

class C {
  var c: Cpp.Owner(C);
  fn Close(unused ref self) {}
}

fn F() {
  var unused c: C = {.c = Cpp.Owner(C).Owner()};
}

// --- nested.carbon
library "[[@TEST_NAME]]";
import Cpp library "owner.h";

class Outer {
  class Inner {
    var outer: Cpp.Owner(Outer);
  }
  var inner: Inner;
  fn Close(unused ref self) {}
}

inline Cpp '''
void Delete(Carbon::Outer* _Nonnull outer) { delete outer; }
''';

// --- from_function_template.carbon
library "[[@TEST_NAME]]";
import Cpp library "owner.h";

class C {
  var c: Cpp.Owner(C);
  fn Close(unused ref self) {}
}

inline Cpp '''
// Instantiated at the end of the file.
// CHECK:STDERR:        ╭─┤ from_function_template.carbon:[[@LINE+43]]:34
// CHECK:STDERR: ->     │ template <class T> void DeleteT(T* p) { delete p; }
// CHECK:STDERR:        ·                                  ╻╷
// CHECK:STDERR:        ·                                  ┗━━━┫ warning: pointer is missing a nullability
// CHECK:STDERR:        ·                                  ││  ┃          type specifier (_Nonnull,
// CHECK:STDERR:        ·                                  ││  ┃          _Nullable, or _Null_unspecified)
// CHECK:STDERR:        ·                                  ││  ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ·                                  ╰─────┤ insert '_Nullable' if the pointer may
// CHECK:STDERR:        ·                                  ││    │ be null
// CHECK:STDERR:        ·                                  ││    │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                  ╰───────┤ insert '_Nonnull' if the pointer
// CHECK:STDERR:        ·                                   │      │ should never be null
// CHECK:STDERR:        ·                                   │      │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                   ╰────────┤ insert ` _Nullable` here
// CHECK:STDERR:        ·                                   │        │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ·                                   ╰──────────┤ insert ` _Nonnull` here
// CHECK:STDERR:        ·                                              │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: fail_destructor_of_field.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./owner.h:13:19
// CHECK:STDERR: ->     │     static_assert(HasClose<T>::value);
// CHECK:STDERR:        ·                   ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: static assertion failed due to requirement
// CHECK:STDERR:        ·                      ┃        'HasClose<Carbon::Main::C, void>::value'
// CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_destructor_of_field.carbon
// CHECK:STDERR:        │ class C {
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ in instantiation of member function
// CHECK:STDERR:        ·            │ 'Owner<Carbon::Main::C>::~Owner' requested here
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: fail_destructor_of_field.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./owner.h:14:8
// CHECK:STDERR: ->     │     p->Close();
// CHECK:STDERR:        ·     ━  ┳
// CHECK:STDERR:        ·        ┗━━┫ error: no member named 'Close' in 'Carbon::Main::C'
// CHECK:STDERR:        ·           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <class T> void DeleteT(T* p) { delete p; }
void Delete(Carbon::C* _Nonnull c) { DeleteT(c); }
''';

// --- fail_destructor_of_field.carbon
library "[[@TEST_NAME]]";
import Cpp library "owner.h";

// `Close` is missing. The error for this is not lost, although the class is
// completed where C++ ignores errors.
class C {
  var c: Cpp.Owner(C);
}

inline Cpp '''
template <class T, int = sizeof(Lval<T>().c)> char Try(int);
template <class T> int Try(...);
static_assert(sizeof(Try<Carbon::C>(0)) == 1);
''';
