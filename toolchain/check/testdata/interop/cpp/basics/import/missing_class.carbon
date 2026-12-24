// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/import/missing_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/import/missing_class.carbon
// CHECK:STDERR:        ╭─┤ <carbon Cpp imports>:1:2
// CHECK:STDERR: ->     │ ;
// CHECK:STDERR:        ·  ┳
// CHECK:STDERR:        · ┏┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_questions.carbon
// CHECK:STDERR:        │ fn ReadField() -> i32 { return P()->x; }
// CHECK:STDERR:        ·                                ──┬───
// CHECK:STDERR:        ·                                  ╰──┤ in completion of type `Cpp.geo.Point` here
// CHECK:STDERR:        ·                                     │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:

// A file can pass pointers to a C++ class along that only a library declares.
// Each question about the class is an error. Without that, C++ code or an `impl`
// lookup in this file could give another answer than in the library.

// --- geo.h

#pragma once

namespace geo {
struct Point {
  int x;
  int Sum() const;
};
}
struct Plain { int x; };

// --- library.carbon
library "[[@TEST_NAME]]";

import Cpp library "geo.h";

fn P() -> Cpp.geo.Point*;
fn X(p: Cpp.geo.Point*) -> i32;
fn Y(p: const Cpp.geo.Point*) -> i32;
fn ByValue(p: Cpp.geo.Point) -> i32;

class Box(T: type) { var p: T*; }
fn B() -> Box(Cpp.geo.Point);

fn S() -> Cpp.Plain*;
fn TakeS(p: Cpp.Plain*);

// --- pass_along.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn AsConst[T: type](p: T*) -> const T* { return p; }

fn Use() {
  X(P());
  X(B().p);
  Y(AsConst(P()));
}

// --- function_of_the_name.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

inline Cpp '''
void Plain(int);
''';

// In C++, a function can have the name of a class.
fn Use() {
  TakeS(S());
  Cpp.Plain(1);
}

// --- defined_later.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Before() { X(P()); }

inline Cpp '''
#include "geo.h"
using namespace geo;
int F(const Point* _Nonnull);
''';

fn After() -> i32 {
  Cpp.F(P());
  X(P());
  return P()->x;
}

// --- fail_todo_questions.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

// CHECK:STDERR:        ╭─┤ fail_todo_questions.carbon:[[@LINE+26]]:32
// CHECK:STDERR: ->     │ fn ReadField() -> i32 { return P()->x; }
// CHECK:STDERR:        ·                                ┳━━━━━
// CHECK:STDERR:        ·                                ┗━━┫ error: member access into object of
// CHECK:STDERR:        ·                                   ┃        incomplete type `Cpp.geo.Point`
// CHECK:STDERR:        ·                                   ┃        [IncompleteTypeInMemberAccess]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ <no location>
// CHECK:STDERR:        · ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ <carbon Cpp imports>:1:2
// CHECK:STDERR: ->     │ ;
// CHECK:STDERR:        ·  ┳
// CHECK:STDERR:        · ┏┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_questions.carbon
// CHECK:STDERR:        │ fn CallMethod() -> i32 { return P()->Sum(); }
// CHECK:STDERR:        ·                                 ─┬──────
// CHECK:STDERR:        ·                                  ╰──┤ in completion of type `Cpp.geo.Point` here
// CHECK:STDERR:        ·                                     │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ReadField() -> i32 { return P()->x; }
// CHECK:STDERR:        ╭─┤ fail_todo_questions.carbon:[[@LINE+32]]:33
// CHECK:STDERR: ->     │ fn CallMethod() -> i32 { return P()->Sum(); }
// CHECK:STDERR:        ·                                 ┳━━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: member access into object of
// CHECK:STDERR:        ·                                    ┃        incomplete type `Cpp.geo.Point`
// CHECK:STDERR:        ·                                    ┃        [IncompleteTypeInMemberAccess]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ <no location>
// CHECK:STDERR:        · ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ <carbon Cpp imports>:1:2
// CHECK:STDERR: ->     │ ;
// CHECK:STDERR:        ·  ┳
// CHECK:STDERR:        · ┏┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_questions.carbon
// CHECK:STDERR:        │ fn Copy() -> i32 { return ByValue(*P()); }
// CHECK:STDERR:        ·                                   ┬───
// CHECK:STDERR:        ·                                   ╰──┤ in completion of type `Cpp.geo.Point`
// CHECK:STDERR:        ·                                      │ here
// CHECK:STDERR:        ·                                      │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ fn ByValue(p: Cpp.geo.Point) -> i32;
// CHECK:STDERR:        ·            ────────┬───────
// CHECK:STDERR:        ·                    ╰──┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn CallMethod() -> i32 { return P()->Sum(); }
// CHECK:STDERR:        ╭─┤ fail_todo_questions.carbon:[[@LINE+57]]:35
// CHECK:STDERR: ->     │ fn Copy() -> i32 { return ByValue(*P()); }
// CHECK:STDERR:        ·                                   ┳━━━
// CHECK:STDERR:        ·                                   ┗━━┫ error: forming value of incomplete type
// CHECK:STDERR:        ·                                      ┃        `Cpp.geo.Point`
// CHECK:STDERR:        ·                                      ┃        [IncompleteTypeInValueConversion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ <no location>
// CHECK:STDERR:        · ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ fn ByValue(p: Cpp.geo.Point) -> i32;
// CHECK:STDERR:        ·            ────────┬───────
// CHECK:STDERR:        ·                    ╰──┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ <carbon Cpp imports>:1:2
// CHECK:STDERR: ->     │ ;
// CHECK:STDERR:        ·  ┳
// CHECK:STDERR:        · ┏┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_questions.carbon
// CHECK:STDERR:        │ fn ToConst() -> i32 { return Y(P()); }
// CHECK:STDERR:        ·                                ┬──
// CHECK:STDERR:        ·                                ╰──┤ in completion of type `const Cpp.geo.Point`
// CHECK:STDERR:        ·                                   │ here
// CHECK:STDERR:        ·                                   │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ fn Y(p: const Cpp.geo.Point*) -> i32;
// CHECK:STDERR:        ·      ───────────┬───────────
// CHECK:STDERR:        ·                 ╰──┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ <carbon Cpp imports>:1:2
// CHECK:STDERR: ->     │ ;
// CHECK:STDERR:        ·  ┳
// CHECK:STDERR:        · ┏┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_todo_questions.carbon
// CHECK:STDERR:        │ fn ToConst() -> i32 { return Y(P()); }
// CHECK:STDERR:        ·                                ─┬─
// CHECK:STDERR:        ·                                 ╰──┤ in completion of type `Cpp.geo.Point` here
// CHECK:STDERR:        ·                                    │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ fn Y(p: const Cpp.geo.Point*) -> i32;
// CHECK:STDERR:        ·      ───────────┬───────────
// CHECK:STDERR:        ·                 ╰──┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Copy() -> i32 { return ByValue(*P()); }
// TODO: The conversion doesn't need the class.
fn ToConst() -> i32 { return Y(P()); }

// --- fail_name.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Before() { X(P()); }
// CHECK:STDERR:        ╭─┤ fail_name.carbon:[[@LINE+7]]:12
// CHECK:STDERR: ->     │ fn Name(p: Cpp.geo.Point*);
// CHECK:STDERR:        ·            ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                  ┗━━┫ error: member name `Point` not found in `Cpp.geo`
// CHECK:STDERR:        ·                     ┃        [MemberNameNotFoundInInstScope]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Name(p: Cpp.geo.Point*);

// --- fail_todo_to_cpp.carbon
// CHECK:STDERR: fail_todo_to_cpp.carbon: error: semantics TODO: `use of imported C++ declaration with no corresponding local import` [SemanticsTodo]
// CHECK:STDERR:
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

inline Cpp '''
// The library can have a better overload or specialization of all of these.
void Overload(const void* _Nullable);
template <class T> void Template(T* _Nonnull);
template <class T> struct ClassTemplate {};
struct Any {
  template <class T> bool operator==(T* _Nonnull) const;
};
''';

// CHECK:STDERR:        ╭─┤ fail_todo_to_cpp.carbon:[[@LINE+10]]:30
// CHECK:STDERR: ->     │ fn Argument() { Cpp.Overload(P()); }
// CHECK:STDERR:        ·                              ┳━━
// CHECK:STDERR:        ·                              ┗━━┫ error: call argument of type `Cpp.geo.Point*`
// CHECK:STDERR:        ·                                 ┃        is not supported
// CHECK:STDERR:        ·                                 ┃        [CppCallArgTypeNotSupported]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR: fail_todo_to_cpp.carbon: error: semantics TODO: `use of imported C++ declaration with no corresponding local import` [SemanticsTodo]
// CHECK:STDERR:
fn Argument() { Cpp.Overload(P()); }
// CHECK:STDERR:        ╭─┤ fail_todo_to_cpp.carbon:[[@LINE+10]]:29
// CHECK:STDERR: ->     │ fn Deduced() { Cpp.Template(P()); }
// CHECK:STDERR:        ·                             ┳━━
// CHECK:STDERR:        ·                             ┗━━┫ error: call argument of type `Cpp.geo.Point*`
// CHECK:STDERR:        ·                                ┃        is not supported
// CHECK:STDERR:        ·                                ┃        [CppCallArgTypeNotSupported]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR: fail_todo_to_cpp.carbon: error: semantics TODO: `use of imported C++ declaration with no corresponding local import` [SemanticsTodo]
// CHECK:STDERR:
fn Deduced() { Cpp.Template(P()); }
// CHECK:STDERR:        ╭─┤ fail_todo_to_cpp.carbon:[[@LINE+39]]:50
// CHECK:STDERR: ->     │ fn Operand(any: Cpp.Any) -> bool { return any == P(); }
// CHECK:STDERR:        ·                                                  ┳━━
// CHECK:STDERR:        ·                                                  ┗━━┫ error: call argument of
// CHECK:STDERR:        ·                                                     ┃        type
// CHECK:STDERR:        ·                                                     ┃        `Cpp.geo.Point*` is
// CHECK:STDERR:        ·                                                     ┃        not supported
// CHECK:STDERR:        ·                                                     ┃        [CppCallArgTypeNotSupported]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR: ->     ╭─┤ fail_todo_to_cpp.carbon
// CHECK:STDERR:        · ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·    ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        ·    ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Use() { TemplateArgument(P()); }
// CHECK:STDERR:        ·            ───┬────────────
// CHECK:STDERR:        ·               ╰──┤ in monomorphization of `TemplateArgument(Cpp.geo.Point)` here
// CHECK:STDERR:        ·                  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR: ->     ╭─┤ fail_todo_to_cpp.carbon
// CHECK:STDERR:        · ┗━━┫ error: semantics TODO: `unsupported type used as template argument`
// CHECK:STDERR:        ·    ┃        [SemanticsTodo]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Use() { TemplateArgument(P()); }
// CHECK:STDERR:        ·            ───┬────────────
// CHECK:STDERR:        ·               ╰──┤ in monomorphization of `TemplateArgument(Cpp.geo.Point)` here
// CHECK:STDERR:        ·                  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_cpp_asks.carbon [InImport]
// CHECK:STDERR:        ├─┤ library.carbon:5:1
// CHECK:STDERR: ->     │ fn P() -> Cpp.geo.Point*;
// CHECK:STDERR:        · ━━━━━━┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·       ┗━━┫ error: semantics TODO: `failed to map Carbon return type to C++ type`
// CHECK:STDERR:        ·          ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Operand(any: Cpp.Any) -> bool { return any == P(); }
fn TemplateArgument[template T: type](unused p: T*) {
  var unused c: Cpp.ClassTemplate(T);
}
fn Use() { TemplateArgument(P()); }

// --- fail_todo_cpp_asks.carbon
// CHECK:STDERR: fail_todo_cpp_asks.carbon: error: semantics TODO: `use of imported C++ declaration with no corresponding local import` [SemanticsTodo]
// CHECK:STDERR:
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_asks.carbon:[[@LINE+15]]:20
// CHECK:STDERR: ->     │ void G() { Carbon::P(); }
// CHECK:STDERR:        ·                    ┳
// CHECK:STDERR:        ·                    ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                       ┃        declares this name for something that is not
// CHECK:STDERR:        ·                       ┃        supported in C++
// CHECK:STDERR:        ·                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ library.carbon
// CHECK:STDERR:        │ fn P() -> Cpp.geo.Point*;
// CHECK:STDERR:        ·                         ┬
// CHECK:STDERR:        ·                         ╰──┤ 'P' has been explicitly marked deleted here
// CHECK:STDERR:        ·                            │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void G() { Carbon::P(); }
''';

// --- fail_todo_declared_later.carbon
// CHECK:STDERR: fail_todo_declared_later.carbon: error: semantics TODO: `use of imported C++ declaration with no corresponding local import` [SemanticsTodo]
// CHECK:STDERR:
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Before() { X(P()); }

// This is no definition, so nothing more is known about the class.
inline Cpp '''
namespace geo { struct Point; }
void F(const geo::Point* _Nonnull);
''';

fn After() {
  X(P());
  // CHECK:STDERR:        ╭─┤ fail_todo_declared_later.carbon:[[@LINE+7]]:9
  // CHECK:STDERR: ->     │   Cpp.F(P());
  // CHECK:STDERR:        ·         ━┳━
  // CHECK:STDERR:        ·          ┗━━┫ error: call argument of type `Cpp.geo.Point*` is not supported
  // CHECK:STDERR:        ·             ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.F(P());
}

// --- fail_namespace.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Before() { X(P()); }

// C++ code can't use a namespace that this file has not declared.
inline Cpp '''
void H(long);
void I() {
  // CHECK:STDERR:        ╭─┤ fail_namespace.carbon:[[@LINE+11]]:19
  // CHECK:STDERR: ->     │   using namespace geo;
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: 'geo' is unavailable: only another library
  // CHECK:STDERR:        ·                      ┃        declares this namespace
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ <no location>
  // CHECK:STDERR:        · ╰──┤ 'geo' has been explicitly marked unavailable here [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  using namespace geo;
  H(0);
}
// CHECK:STDERR:        ╭─┤ fail_namespace.carbon:[[@LINE+22]]:19
// CHECK:STDERR: ->     │ namespace alias = geo;
// CHECK:STDERR:        ·                   ┳
// CHECK:STDERR:        ·                   ┗━━┫ error: 'geo' is unavailable: only another library
// CHECK:STDERR:        ·                      ┃        declares this namespace
// CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ <no location>
// CHECK:STDERR:        · ╰──┤ 'geo' has been explicitly marked unavailable here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_kind.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./geo.h:10:8
// CHECK:STDERR: ->     │ struct Plain { int x; };
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        · ┏━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
namespace alias = geo;
''';

// --- fail_todo_other_kind.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

inline Cpp '''
union Plain;
''';

fn Use() { TakeS(S()); }
