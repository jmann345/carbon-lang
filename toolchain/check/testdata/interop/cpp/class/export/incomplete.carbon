// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/incomplete.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/incomplete.carbon

// --- call.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

// Argument-dependent lookup asks whether `X` is complete, but doesn't need that.
inline Cpp '''
bool Same(Carbon::X* p, Carbon::X* q);
bool CallSame(Carbon::X* p) { return Same(p, &*p); }
''';

class X {
  var n: i32;
}

// The class is complete for C++ from here on.
inline Cpp '''
static_assert(sizeof(Carbon::X) == 4);
int Get(Carbon::X* p) { return p->n; }
''';

// --- handle.carbon
library "[[@TEST_NAME]]";

class Handle;

fn Open() -> Handle*;

// --- call_imported.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "handle";

inline Cpp '''
bool IsOpen(Carbon::Handle* p) { return p != nullptr; }
bool OpenAndCheck() {
  Carbon::Handle* p = Carbon::Open();
  return IsOpen(p);
}
''';

// --- overload.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Base {}
class Derived;

// As in C++, the base class of a class that is only declared is not known.
inline Cpp '''
int Take(Carbon::Base* p) = delete;
int Take(void* p);
int CallTake(Carbon::Derived* p) { return Take(p); }
''';

// --- c_style_cast.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Base {}
class Derived;

// As in C++, this reinterprets the pointer, because the base class is not known.
inline Cpp '''
Carbon::Base* Cast(Carbon::Derived* p) { return (Carbon::Base*)p; }
''';

// --- noexcept_delete.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

// Asks whether the destructor can throw, so it looks into the class.
inline Cpp '''
#pragma clang diagnostic ignored "-Wdelete-incomplete"
#pragma clang diagnostic ignored "-Wunevaluated-expression"
constexpr bool DeleteIsNoexcept = noexcept(delete (Carbon::X*)nullptr);
''';

class X {}

// The class is complete here, so this is no warning.
inline Cpp '''
#pragma clang diagnostic warning "-Wdelete-incomplete"
void Destroy(Carbon::X* p) { delete p; }
''';

// --- warn_delete.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ warn_delete.carbon:[[@LINE+14]]:29
// CHECK:STDERR:        │ class X;
// CHECK:STDERR:        ·        ┬
// CHECK:STDERR:        ·        ╰──┤ forward declaration of 'Carbon::Main::X' [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Delete(Carbon::X* p) { delete p; }
// CHECK:STDERR:        ·                             ┳      ━
// CHECK:STDERR:        ·                             ┗━━┫ warning: deleting pointer to incomplete type
// CHECK:STDERR:        ·                                ┃          'Carbon::X' (aka 'Carbon::Main::X') is
// CHECK:STDERR:        ·                                ┃          incompatible with C++2c and may cause
// CHECK:STDERR:        ·                                ┃          undefined behavior
// CHECK:STDERR:        ·                                ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Delete(Carbon::X* p) { delete p; }
''';

// --- fail_sizeof.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_sizeof.carbon:[[@LINE+12]]:21
// CHECK:STDERR:        │ class X;
// CHECK:STDERR:        ·        ┬
// CHECK:STDERR:        ·        ╰──┤ forward declaration of 'Carbon::Main::X' [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Size() { return sizeof(Carbon::X); }
// CHECK:STDERR:        ·                     ┳     ━━━━━━━━━━━
// CHECK:STDERR:        ·                     ┗━━┫ error: invalid application of 'sizeof' to an incomplete
// CHECK:STDERR:        ·                        ┃        type 'Carbon::X' (aka 'Carbon::Main::X')
// CHECK:STDERR:        ·                        ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Size() { return sizeof(Carbon::X); }
''';

// --- fail_member.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_member.carbon:[[@LINE+12]]:33
// CHECK:STDERR:        │ class X;
// CHECK:STDERR:        ·        ┬
// CHECK:STDERR:        ·        ╰──┤ forward declaration of 'Carbon::Main::X' [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Get(Carbon::X* p) { return p->n; }
// CHECK:STDERR:        ·                                 ┳
// CHECK:STDERR:        ·                                 ┗━━┫ error: member access into incomplete type
// CHECK:STDERR:        ·                                    ┃        'Carbon::X' (aka 'Carbon::Main::X')
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Get(Carbon::X* p) { return p->n; }
''';

// --- fail_operator.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+9]]:35
// CHECK:STDERR: ->     │ int Add(Carbon::X* p) { return *p + 1; }
// CHECK:STDERR:        ·                                ━━ ┳ ━
// CHECK:STDERR:        ·                                   ┗━━┫ error: invalid operands to binary
// CHECK:STDERR:        ·                                      ┃        expression ('Carbon::X' (aka
// CHECK:STDERR:        ·                                      ┃        'Carbon::Main::X') and 'int')
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Add(Carbon::X* p) { return *p + 1; }
''';

// --- fail_by_value.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

inline Cpp '''
int Take(Carbon::X x);
// CHECK:STDERR:        ╭─┤ fail_by_value.carbon:[[@LINE+13]]:42
// CHECK:STDERR:        │ class X;
// CHECK:STDERR:        ·        ┬
// CHECK:STDERR:        ·        ╰──┤ forward declaration of 'Carbon::Main::X' [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int CallTake(Carbon::X* p) { return Take(*p); }
// CHECK:STDERR:        ·                                          ┳━
// CHECK:STDERR:        ·                                          ┗━━┫ error: argument type 'Carbon::X'
// CHECK:STDERR:        ·                                             ┃        (aka 'Carbon::Main::X') is
// CHECK:STDERR:        ·                                             ┃        incomplete
// CHECK:STDERR:        ·                                             ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int CallTake(Carbon::X* p) { return Take(*p); }
''';

// --- fail_base_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

class X;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_base_class.carbon:[[@LINE+11]]:18
// CHECK:STDERR:        │ class X;
// CHECK:STDERR:        ·        ┬
// CHECK:STDERR:        ·        ╰──┤ forward declaration of 'Carbon::Main::X' [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ struct Derived : Carbon::X {};
// CHECK:STDERR:        ·                  ━━━━┳━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: base class has incomplete type
// CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct Derived : Carbon::X {};
''';

// --- fail_template.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "handle";

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_template.carbon:[[@LINE+19]]:41
// CHECK:STDERR: ->     │ template <typename T> struct Holder { T value; };
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: field has incomplete type
// CHECK:STDERR:        ·                                            ┃        'Carbon::Main::Handle'
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        │ Holder<Carbon::Handle> holder;
// CHECK:STDERR:        ·                        ┬
// CHECK:STDERR:        ·                        ╰──┤ in instantiation of template class
// CHECK:STDERR:        ·                           │ 'Holder<Carbon::Main::Handle>' requested here
// CHECK:STDERR:        ·                           │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ handle.carbon
// CHECK:STDERR:        │ class Handle;
// CHECK:STDERR:        ·             ┬
// CHECK:STDERR:        ·             ╰──┤ forward declaration of 'Carbon::Main::Handle'
// CHECK:STDERR:        ·                │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <typename T> struct Holder { T value; };
Holder<Carbon::Handle> holder;
''';
