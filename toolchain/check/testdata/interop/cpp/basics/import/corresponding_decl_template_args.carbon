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

// Types and template arguments that a type in another library's interface can
// have. Only what is known to be translated right is. The use of another one is
// an error, even if this file has a declaration of the type.

// --- types.h

#pragma once

struct S { int x; int M(int) const; };
enum class E { A, B };
template <class T> struct Table { static inline T values[] = {1, 2, 4}; };
int Function(int);
extern int global;
extern int array[3];
struct WithArray { int numbers[4]; };

// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+75]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+64]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+53]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+42]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+31]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+20]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+9]]:26
// CHECK:STDERR: ->     │ template <auto V> struct Value {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <auto V> struct Value {};
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_values.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_values.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+9]]:27
// CHECK:STDERR: ->     │ template <auto& V> struct Reference {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <auto& V> struct Reference {};
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_function_attributes.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: function_attributes.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+141]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_function_attributes.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: function_attributes.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+130]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_function_attributes.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: function_attributes.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+119]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_function_attributes.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: function_attributes.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+108]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_function_attributes.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: function_attributes.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+97]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_function_attributes.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: function_attributes.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+86]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+75]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+64]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+53]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+42]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+31]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+20]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_other_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: other_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+9]]:27
// CHECK:STDERR: ->     │ template <class T> struct Type {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <class T> struct Type {};
template <template <class> class T> struct Template {};

// --- translated.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
inline Cpp '''
using ValueArgs = Type<void(Value<3>, Value<E::B>, Value<true>, Value<nullptr>,
                         Value<static_cast<int S::*>(nullptr)>,
                         Template<Table>)>;
using FunctionArg = Type<int (*)(const S&, S&&, volatile E*, ...) noexcept>;
using MethodArg = Type<S (S::*)(int*) const volatile&&>;
using ArrayArg = Type<const int (&)[3][4]>;
using UnknownBoundArg = Type<S* (*)[]>;
''';

fn GetValueArgs() -> Cpp.ValueArgs*;
fn GetFunctionArg() -> Cpp.FunctionArg*;
fn GetMethodArg() -> Cpp.MethodArg*;
fn GetArrayArg() -> Cpp.ArrayArg*;
fn GetUnknownBoundArg() -> Cpp.UnknownBoundArg*;

// --- use_of_translated.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "translated";

inline Cpp '''
using V = Type<void(Value<3>, Value<E::B>, Value<true>, Value<nullptr>,
                    Value<static_cast<int S::*>(nullptr)>,
                    Template<Table>)>;
using F = Type<int (*)(const S&, S&&, volatile E*, ...) noexcept>;
using M = Type<S (S::*)(int*) const volatile&&>;
using A = Type<const int (&)[3][4]>;
using U = Type<S* (*)[]>;
void TakeValueArgs(const V&);
void TakeFunctionArg(const F&);
void TakeMethodArg(const M&);
void TakeArrayArg(const A&);
void TakeUnknownBoundArg(const U&);
''';

fn Use() {
  Cpp.TakeValueArgs(*GetValueArgs());
  Cpp.TakeFunctionArg(*GetFunctionArg());
  Cpp.TakeMethodArg(*GetMethodArg());
  Cpp.TakeArrayArg(*GetArrayArg());
  Cpp.TakeUnknownBoundArg(*GetUnknownBoundArg());
}

// --- other_values.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
inline Cpp '''
using FunctionValue = Value<&Function>;
using MethodValue = Value<&S::M>;
using FieldValue = Value<&S::x>;
using PointerValue = Value<&global>;
using ElementValue = Value<&array[2]>;
using ClassValue = Value<WithArray{{1, 2}}>;
using FloatValue = Value<1.5f>;
// In a file that only has the header, the type of `values` is still `int[]`.
using TableValue = Reference<Table<int>::values>;
''';

fn GetFunction() -> Cpp.FunctionValue*;
fn GetMethod() -> Cpp.MethodValue*;
fn GetField() -> Cpp.FieldValue*;
fn GetPointer() -> Cpp.PointerValue*;
fn GetElement() -> Cpp.ElementValue*;
fn GetClass() -> Cpp.ClassValue*;
fn GetFloat() -> Cpp.FloatValue*;
fn GetTable() -> Cpp.TableValue*;

// --- fail_todo_use_of_other_values.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "other_values";

alias A = GetFunction;
alias B = GetMethod;
alias C = GetField;
alias D = GetPointer;
alias E = GetElement;
alias F = GetClass;
alias G = GetFloat;
alias H = GetTable;

// --- function_attributes.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
// Clang's importer drops the first four, and the mangled name has none of them.
inline Cpp '''
using NonBlocking = Type<void (*)(int) [[clang::nonblocking]]>;
using NonAllocating = Type<S (*(*)(int))(void (*)() [[clang::nonallocating]])>;
using CfiUnchecked = Type<void (__attribute__((cfi_unchecked_callee)) *)(int)>;
using ObjectSize =
    Type<void (*)(void* const __attribute__((pass_object_size(0))))>;
using NoReturn = Type<void (__attribute__((noreturn)) *)(int)>;
using CallingConvention = Type<void (__attribute__((ms_abi)) *)(int)>;
''';

fn GetNonBlocking() -> Cpp.NonBlocking*;
fn GetNonAllocating() -> Cpp.NonAllocating*;
fn GetCfiUnchecked() -> Cpp.CfiUnchecked*;
fn GetObjectSize() -> Cpp.ObjectSize*;
fn GetNoReturn() -> Cpp.NoReturn*;
fn GetCallingConvention() -> Cpp.CallingConvention*;

// --- fail_todo_use_of_function_attributes.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "function_attributes";

alias A = GetNonBlocking;
alias B = GetNonAllocating;
alias C = GetCfiUnchecked;
alias D = GetObjectSize;
alias E = GetNoReturn;
alias F = GetCallingConvention;

// --- other_types.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
inline Cpp '''
using Vector = Type<int __attribute__((vector_size(16)))>;
using Atomic = Type<_Atomic(int)*>;
using BitInt = Type<_BitInt(7)>;
using Complex = Type<_Complex float>;
using Restrict = Type<int* __restrict*>;
using AddressSpace = Type<int __attribute__((address_space(1)))*>;
// Clang's importer takes `__fp16` for this. The mangled name shows it.
using HalfFloat = Type<_Float16*>;
''';

fn GetVector() -> Cpp.Vector*;
fn GetAtomic() -> Cpp.Atomic*;
fn GetBitInt() -> Cpp.BitInt*;
fn GetComplex() -> Cpp.Complex*;
fn GetRestrict() -> Cpp.Restrict*;
fn GetAddressSpace() -> Cpp.AddressSpace*;
fn GetHalfFloat() -> Cpp.HalfFloat*;

// --- fail_todo_use_of_other_types.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "other_types";

alias A = GetVector;
alias B = GetAtomic;
alias C = GetBitInt;
alias D = GetComplex;
alias E = GetRestrict;
alias F = GetAddressSpace;
alias G = GetHalfFloat;
