// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/aggregate_params.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/aggregate_params.carbon

// C++ has a parameter for each part of a tuple or struct pattern.

// --- call.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn F((unused a: i32, unused ref b: i32), {.c = unused c: i32}, unused d: i32) {}

inline Cpp '''c++
inline void Call(int& n) { Carbon::F(1, n, 3, 4); }
static_assert(__is_same(decltype(&Carbon::F), void (*)(int, int&, int, int)));
''';

// --- fail_wrong_arguments.carbon

library "[[@TEST_NAME]]";

import Cpp;

fn TooFew((unused a: i32, unused b: i32)) {}
fn TooMany((unused a: i32,), ()) {}

inline Cpp '''c++
inline void Call() {
  // CHECK:STDERR:        ╭─┤ fail_wrong_arguments.carbon:[[@LINE+13]]:19
  // CHECK:STDERR:        │ fn TooFew((unused a: i32, unused b: i32)) {}
  // CHECK:STDERR:        ·                                           ┬
  // CHECK:STDERR:        ·                                           ╰──┤ 'TooFew' declared here
  // CHECK:STDERR:        ·                                              │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::TooFew(1);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━  ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: too few arguments to function call, expected 2,
  // CHECK:STDERR:        ·                      ┃        have 1
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::TooFew(1);
  // CHECK:STDERR:        ╭─┤ fail_wrong_arguments.carbon:[[@LINE+13]]:22
  // CHECK:STDERR:        │ fn TooMany((unused a: i32,), ()) {}
  // CHECK:STDERR:        ·                                  ┬
  // CHECK:STDERR:        ·                                  ╰──┤ 'TooMany' declared here
  // CHECK:STDERR:        ·                                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::TooMany(1, 2);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━    ┳
  // CHECK:STDERR:        ·                      ┗━━┫ error: too many arguments to function call, expected
  // CHECK:STDERR:        ·                         ┃        1, have 2
  // CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::TooMany(1, 2);
}
''';

// --- fail_todo_default_value.carbon

library "[[@TEST_NAME]]";

import Cpp;

// TODO: Export the default values of tuple and struct patterns.
fn Whole((unused a: i32, unused b: i32) = (1, 2)) {}
fn Parts((unused a: i32 = 1, unused b: i32 = 2)) {}

inline Cpp '''c++
inline void Call() {
  Carbon::Whole(1, 2);
  // CHECK:STDERR:        ╭─┤ fail_todo_default_value.carbon:[[@LINE+13]]:17
  // CHECK:STDERR:        │ fn Whole((unused a: i32, unused b: i32) = (1, 2)) {}
  // CHECK:STDERR:        ·                                                   ┬
  // CHECK:STDERR:        ·                                                   ╰──┤ 'Whole' declared here
  // CHECK:STDERR:        ·                                                      │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::Whole();
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━ ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: too few arguments to function call, expected 2, have
  // CHECK:STDERR:        ·                    ┃        0
  // CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Whole();
  // CHECK:STDERR:        ╭─┤ fail_todo_default_value.carbon:[[@LINE+13]]:18
  // CHECK:STDERR:        │ fn Parts((unused a: i32 = 1, unused b: i32 = 2)) {}
  // CHECK:STDERR:        ·                                                  ┬
  // CHECK:STDERR:        ·                                                  ╰──┤ 'Parts' declared here
  // CHECK:STDERR:        ·                                                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::Parts(1);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━  ┳
  // CHECK:STDERR:        ·                  ┗━━┫ error: too few arguments to function call, expected 2,
  // CHECK:STDERR:        ·                     ┃        have 1
  // CHECK:STDERR:        ·                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::Parts(1);
}
''';

// --- fail_error_in_pattern.carbon

library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_error_in_pattern.carbon:[[@LINE+7]]:36
// CHECK:STDERR: ->     │ fn Tuple((unused a: i32, unused b: UndefinedInTuple), unused c: i32) {}
// CHECK:STDERR:        ·                                    ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                    ┗━━┫ error: name `UndefinedInTuple` not found
// CHECK:STDERR:        ·                                       ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Tuple((unused a: i32, unused b: UndefinedInTuple), unused c: i32) {}
// CHECK:STDERR:        ╭─┤ fail_error_in_pattern.carbon:[[@LINE+7]]:27
// CHECK:STDERR: ->     │ fn Struct({.a = unused a: UndefinedInStruct}, unused b: i32, unused c: i32) {}
// CHECK:STDERR:        ·                           ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·                                   ┗━━┫ error: name `UndefinedInStruct` not found
// CHECK:STDERR:        ·                                      ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Struct({.a = unused a: UndefinedInStruct}, unused b: i32, unused c: i32) {}
// CHECK:STDERR:        ╭─┤ fail_error_in_pattern.carbon:[[@LINE+8]]:44
// CHECK:STDERR: ->     │ fn Nested((unused a: i32, {.b = (unused b: UndefinedNested,)}), unused c: i32,
// CHECK:STDERR:        ·                                            ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                            ┗━━┫ error: name `UndefinedNested`
// CHECK:STDERR:        ·                                               ┃        not found
// CHECK:STDERR:        ·                                               ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Nested((unused a: i32, {.b = (unused b: UndefinedNested,)}), unused c: i32,
          (), unused d: i32) {}

base class C {
  // CHECK:STDERR:        ╭─┤ fail_error_in_pattern.carbon:[[@LINE+7]]:61
  // CHECK:STDERR: ->     │   virtual fn Virtual(unused self, (unused a: i32, unused b: UndefinedInVirtual),
  // CHECK:STDERR:        ·                                                             ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: name `UndefinedInVirtual` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Virtual(unused self, (unused a: i32, unused b: UndefinedInVirtual),
                     unused c: i32, unused d: i32) {}
}

inline Cpp '''c++
inline void Call() {
  Carbon::Tuple(1);
  Carbon::Struct(1, 2);
  Carbon::Nested(1, 2);
}
static_assert(sizeof(Carbon::C) > 0);
''';

// --- fail_repeated_field.carbon

library "[[@TEST_NAME]]";

import Cpp;

// The pattern is an error itself, so C++ sees one parameter.
// CHECK:STDERR:        ╭─┤ fail_repeated_field.carbon:[[@LINE+10]]:28
// CHECK:STDERR: ->     │ fn F({.a = unused a: i32, .a = unused b: i32}, unused c: i32) {}
// CHECK:STDERR:        ·        ┬                   ┳
// CHECK:STDERR:        ·        │                   ┗━━┫ error: duplicated field name `a` in struct
// CHECK:STDERR:        ·        │                      ┃        pattern
// CHECK:STDERR:        ·        │                      ┃        [StructNameDuplicate]
// CHECK:STDERR:        ·        ╰────────────────────────┤ field with the same name here
// CHECK:STDERR:        ·                                 │ [StructNamePrevious]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F({.a = unused a: i32, .a = unused b: i32}, unused c: i32) {}

inline Cpp '''c++
inline void Call() { Carbon::F(1); }
''';

// --- fail_error_in_override.carbon

library "[[@TEST_NAME]]";

import Cpp;

base class Base {
  // CHECK:STDERR:        ╭─┤ fail_error_in_override.carbon:[[@LINE+7]]:34
  // CHECK:STDERR: ->     │   virtual fn F(self, (a: i32, b: UndefinedInBase), c: i32);
  // CHECK:STDERR:        ·                                  ━━━┳━━━━━━━━━━━
  // CHECK:STDERR:        ·                                     ┗━━┫ error: name `UndefinedInBase` not found
  // CHECK:STDERR:        ·                                        ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, (a: i32, b: UndefinedInBase), c: i32);
  // CHECK:STDERR:        ╭─┤ fail_error_in_override.carbon:[[@LINE+9]]:40
  // CHECK:STDERR: ->     │   virtual fn G(self, (a: i32, b: i32 = true));
  // CHECK:STDERR:        ·                                        ┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ error: cannot implicitly convert
  // CHECK:STDERR:        ·                                           ┃        expression of type `bool` to
  // CHECK:STDERR:        ·                                           ┃        `i32`
  // CHECK:STDERR:        ·                                           ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn G(self, (a: i32, b: i32 = true));
  virtual fn H(self);
}

// The thunks of `F` and `G` don't have the parameters that C++ expects.
class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_error_in_override.carbon:[[@LINE+7]]:56
  // CHECK:STDERR: ->     │   override fn F(unused self, (unused a: i32, unused b: UndefinedInDerived),
  // CHECK:STDERR:        ·                                                        ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: name `UndefinedInDerived` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(unused self, (unused a: i32, unused b: UndefinedInDerived),
                unused c: i32) {}
  override fn G(unused self, (unused a: i32, unused b: i32)) {}
  override fn H(unused self) {}
}

inline Cpp '''c++
inline void Call(Carbon::Derived* d) { d->H(); }
''';

// --- fail_error_in_first_virtual_function.carbon

library "[[@TEST_NAME]]";

import Cpp;

// C++ doesn't have `F`, so `G` is in another slot there.
base class Base {
  // CHECK:STDERR:        ╭─┤ fail_error_in_first_virtual_function.carbon:[[@LINE+14]]:25
  // CHECK:STDERR: ->     │   virtual fn F(self, a: Undefined);
  // CHECK:STDERR:        ·                         ━━━━┳━━━━
  // CHECK:STDERR:        ·                             ┗━━┫ error: name `Undefined` not found
  // CHECK:STDERR:        ·                                ┃        [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_error_in_first_virtual_function.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   virtual fn F(self, a: Undefined);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
  // CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, a: Undefined);
  virtual fn G(self);
}

class Derived {
  extend base: Base;
  override fn G(unused self) {}
}

inline Cpp '''c++
inline void Call(Carbon::Derived* d) { d->G(); }
''';

// --- fail_todo_expression_in_pattern.carbon

library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_pattern.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ fn F((unused a: i32, 5), unused b: i32) {}
// CHECK:STDERR:        ·                      ┳
// CHECK:STDERR:        ·                      ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·                         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F((unused a: i32, 5), unused b: i32) {}

inline Cpp '''c++
inline void Call() { Carbon::F(1, 2); }
''';

// --- fail_todo_expression_in_override.carbon

library "[[@TEST_NAME]]";

import Cpp;

base class Base {
  // CHECK:STDERR:        ╭─┤ fail_todo_expression_in_override.carbon:[[@LINE+7]]:31
  // CHECK:STDERR: ->     │   virtual fn F(self, (a: i32, 5), b: i32);
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        ·                               ┗━━┫ error: semantics TODO: `expression pattern`
  // CHECK:STDERR:        ·                                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, (a: i32, 5), b: i32);
}

// The thunk for `F` doesn't have the parameters that C++ expects.
class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_todo_expression_in_override.carbon:[[@LINE+8]]:46
  // CHECK:STDERR: ->     │   override fn F(unused self, (unused a: i32, 5), unused b: i32) {}
  // CHECK:STDERR:        ·                                              ┳
  // CHECK:STDERR:        ·                                              ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·                                                 ┃        `expression pattern`
  // CHECK:STDERR:        ·                                                 ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(unused self, (unused a: i32, 5), unused b: i32) {}
}

inline Cpp '''c++
inline void Call(Carbon::Base* b) { b->F(1, 2); }
static_assert(sizeof(Carbon::Derived) > 0);
''';

// --- fail_incomplete_type_in_pattern.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Incomplete;
// CHECK:STDERR:        ╭─┤ fail_incomplete_type_in_pattern.carbon:[[@LINE+52]]:22
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F((unused a: i32, var unused b: Incomplete), unused c: i32) {}
// CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: parameter has incomplete type `Incomplete` in
// CHECK:STDERR:        ·                         ┃        function definition
// CHECK:STDERR:        ·                         ┃        [IncompleteTypeInFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_incomplete_type_in_pattern.carbon:[[@LINE+40]]:1
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F((unused a: i32, var unused b: Incomplete), unused c: i32) {}
// CHECK:STDERR:        · ━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·    ┗━━┫ error: parameter has incomplete type `Incomplete` in function definition
// CHECK:STDERR:        ·    │  ┃        [IncompleteTypeInFunctionParam]
// CHECK:STDERR:        ·    ╰────┤ while building thunk calling this function [ThunkCallee]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_incomplete_type_in_pattern.carbon:[[@LINE+28]]:22
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F((unused a: i32, var unused b: Incomplete), unused c: i32) {}
// CHECK:STDERR:        · ─────────────────────┳━━━━━━━━━━━━━━━━━━━━━━━───────────────────
// CHECK:STDERR:        ·                      ┗━━┫ error: initializing `var` parameter of incomplete type
// CHECK:STDERR:        ·                      │  ┃        `Incomplete`
// CHECK:STDERR:        ·                      │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·                      ╰────┤ initializing function parameter
// CHECK:STDERR:        ·                      │    │ [InCallToFunctionParam]
// CHECK:STDERR:        ·                      ╰──────┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_incomplete_type_in_pattern.carbon:[[@LINE+13]]:64
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·                 ┬
// CHECK:STDERR:        ·                 ╰──┤ forward declaration of 'Carbon::Main::Incomplete'
// CHECK:STDERR:        ·                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F((unused a: i32, var unused b: Incomplete), unused c: i32) {}
// CHECK:STDERR:        ·                                                                ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: variable has incomplete type 'Carbon::Main::Incomplete'
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F((unused a: i32, var unused b: Incomplete), unused c: i32) {}

inline Cpp '''c++
// CHECK:STDERR:        ╭─┤ fail_incomplete_type_in_pattern.carbon:[[@LINE+14]]:33
// CHECK:STDERR:        │ fn F((unused a: i32, var unused b: Incomplete), unused c: i32) {}
// CHECK:STDERR:        ·                                                                ┬
// CHECK:STDERR:        ·                                                                ╰──┤ 'F' declared
// CHECK:STDERR:        ·                                                                   │ here
// CHECK:STDERR:        ·                                                                   │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void Call() { Carbon::F(1); }
// CHECK:STDERR:        ·                      ━━━━━━━━━  ┳
// CHECK:STDERR:        ·                                 ┗━━┫ error: too few arguments to function call,
// CHECK:STDERR:        ·                                    ┃        expected 3, have 1
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void Call() { Carbon::F(1); }
''';

// --- fail_todo_var_pattern.carbon

library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_var_pattern.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn F(var (unused a: i32, unused b: i32)) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(var (unused a: i32, unused b: i32)) {}

inline Cpp '''c++
// CHECK:STDERR:        ╭─┤ fail_todo_var_pattern.carbon:[[@LINE+15]]:30
// CHECK:STDERR:        │ fn F(var (unused a: i32, unused b: i32)) {}
// CHECK:STDERR:        ·                                          ┬
// CHECK:STDERR:        ·                                          ╰──┤ 'F' has been explicitly marked
// CHECK:STDERR:        ·                                             │ deleted here
// CHECK:STDERR:        ·                                             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline void Call() { Carbon::F(1, 2); }
// CHECK:STDERR:        ·                              ┳
// CHECK:STDERR:        ·                              ┗━━┫ error: attempt to use a deleted function:
// CHECK:STDERR:        ·                                 ┃        Carbon declares this name for something
// CHECK:STDERR:        ·                                 ┃        that is not supported in C++
// CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void Call() { Carbon::F(1, 2); }
''';
