// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/import/corresponding_decl_template_args.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/import/corresponding_decl_template_args.carbon

// Template arguments that are values, in a type in another library's interface.
// Only what is known to be translated right is. The use of another one is an
// error, even if this file has a declaration of the type.

// --- types.h

#pragma once

struct Base { int in_base; };
struct S : Base {
  int x;
  int Overloaded(int) const;
  template <class T> int Overloaded(T) const;
};
int Overloaded(int);
template <class T> int Overloaded(T);
extern S global;
extern int array[3];

struct WithMemberPointer { int S::* _Nullable member; int i; };
struct WithoutActiveMember {
  union U { int a; float b; constexpr U() {} } u;
  int i = 4;
};
struct WithArray { int numbers[4]; };

// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_function_template.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+20]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ specialization of a function or variable template`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_function_template.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+9]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ specialization of a function or variable template`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <auto V> struct Holder {};
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+64]]:30
// CHECK:STDERR: ->     │ template <int S::* V> struct MemberHolder {};
// CHECK:STDERR:        ·                              ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE-14]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE-25]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE-36]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE-47]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE-58]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Holder {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <int S::* V> struct MemberHolder {};
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+9]]:27
// CHECK:STDERR: ->     │ template <class T> struct TypeHolder {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <class T> struct TypeHolder {};
using PlainFunction = Holder<static_cast<int (*)(int)>(&Overloaded)>;
using PlainMethod = Holder<static_cast<int (S::*)(int) const>(&S::Overloaded)>;
using TemplateFunction = Holder<&Overloaded<int>>;
using TemplateMethod = Holder<&S::Overloaded<int>>;
using MemberOfBase = MemberHolder<static_cast<int S::*>(&Base::in_base)>;
using NullMember = Holder<WithMemberPointer{nullptr, 3}>;
using NoActiveMember = Holder<WithoutActiveMember{}>;
using Array = Holder<WithArray{{1, 2}}>;
using Element = Holder<&array[2]>;
using Float = Holder<1.5f>;
using HalfFloatType = TypeHolder<_Float16*>;

// --- library.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn GetPlainFunction() -> Cpp.PlainFunction*;
fn GetPlainMethod() -> Cpp.PlainMethod*;

fn GetTemplateFunction() -> Cpp.TemplateFunction*;
fn GetTemplateMethod() -> Cpp.TemplateMethod*;
fn GetMemberOfBase() -> Cpp.MemberOfBase*;
fn GetNullMember() -> Cpp.NullMember*;
fn GetNoActiveMember() -> Cpp.NoActiveMember*;
fn GetArray() -> Cpp.Array*;
fn GetElement() -> Cpp.Element*;
fn GetFloat() -> Cpp.Float*;
fn GetHalfFloatType() -> Cpp.HalfFloatType*;

// --- use_of_library.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "library";

fn PlainFunction() -> Cpp.PlainFunction* { return GetPlainFunction(); }
fn PlainMethod() -> Cpp.PlainMethod* { return GetPlainMethod(); }

// --- fail_todo_function_template.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "library";

// `Overloaded(int)` has the same name and type.
alias A = GetTemplateFunction;
alias B = GetTemplateMethod;

// --- fail_todo_other_values.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "library";

alias A = GetMemberOfBase;
alias B = GetNullMember;
alias C = GetNoActiveMember;
alias D = GetArray;
alias E = GetElement;
alias F = GetFloat;

// Clang's importer takes `__fp16` for `_Float16`. The mangled name shows it.
alias G = GetHalfFloatType;
