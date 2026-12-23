// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/import/corresponding_decl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/import/corresponding_decl.carbon

// Each file has a C++ AST of its own. For a C++ type in the interface of another
// library, the declaration that corresponds to it is used.

// --- types.h

#pragma once

struct S {
  int x;
  struct { int a; } other;
  struct { int b; } unnamed;
};
enum class EnumClass : short { A = 5 };
extern "C" {
// CHECK:STDERR:        ╷ ╭── included from: library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+23]]:1
// CHECK:STDERR: ->     │ struct CStruct {};
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ warning: empty struct has size 0 in C, size 1 in C++
// CHECK:STDERR:        ·    ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: use_of_library.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+15]]:1
// CHECK:STDERR: ->     │ struct CStruct {};
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ warning: empty struct has size 0 in C, size 1 in C++
// CHECK:STDERR:        ·    ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: fail_const_arg.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./types.h:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ struct CStruct {};
// CHECK:STDERR:        · ┳
// CHECK:STDERR:        · ┗━━┫ warning: empty struct has size 0 in C, size 1 in C++
// CHECK:STDERR:        ·    ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct CStruct {};
}
struct SameAsFunction_ {};
void SameAsFunction_();
typedef struct { int x; } Unnamed;
typedef enum { UnnamedA } UnnamedEnum;
extern int global;
int Overloaded(int);
int Overloaded(long);

template <class T> struct Box {};
template <class T, int N> struct Array { struct Nested {}; };
template <auto V> struct Auto {};
template <bool B> struct Bool {};
template <EnumClass E> struct Enumerator {};
template <int S::* M> struct Member {};
template <const int* P> struct Pointer {};
template <class... T> struct Pack {};
template <template <class> class T> struct Template {};

// --- library.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";

inline Cpp '''
using AutoArg = Auto<'c'>;
using BoolArg = Bool<true>;
using ClassArg = Box<S>;
using ConstArg = Box<const S>;
using EnumArg = Enumerator<EnumClass::A>;
using FunctionArg = Auto<static_cast<int (*)(long)>(&Overloaded)>;
using ExternC = CStruct;
using FunctionTypeArg = Box<S*(int, S&)>;
using IntArg = Array<int, 3>;
using MemberArg = Member<&S::x>;
using NullArg = Pointer<nullptr>;
using PackArg = Pack<int, S*, EnumClass>;
using PointerArg = Pointer<&global>;
using PointerTypeArg = Box<S*>;
using SameAsFunction = struct SameAsFunction_;
using SpecializationMember = Array<S, 2>::Nested;
using TemplateArg = Template<Box>;
using TypedefClass = Unnamed;
using TypedefEnum = UnnamedEnum;
using UnnamedMember = decltype(S::unnamed);
''';

fn GetAutoArg() -> Cpp.AutoArg*;
fn GetBoolArg() -> Cpp.BoolArg*;
fn GetClassArg() -> Cpp.ClassArg*;
fn GetConstArg() -> Cpp.ConstArg*;
fn GetEnumArg() -> Cpp.EnumArg*;
fn GetFunctionArg() -> Cpp.FunctionArg*;
fn GetExternC() -> Cpp.ExternC*;
fn GetFunctionTypeArg() -> Cpp.FunctionTypeArg*;
fn GetIntArg() -> Cpp.IntArg*;
fn GetMemberArg() -> Cpp.MemberArg*;
fn GetNullArg() -> Cpp.NullArg*;
fn GetPackArg() -> Cpp.PackArg*;
fn GetPointerArg() -> Cpp.PointerArg*;
fn GetPointerTypeArg() -> Cpp.PointerTypeArg*;
fn GetSameAsFunction() -> Cpp.SameAsFunction*;
fn GetSpecializationMember() -> Cpp.SpecializationMember*;
fn GetTemplateArg() -> Cpp.TemplateArg*;
fn GetTypedefClass() -> Cpp.TypedefClass*;
fn GetTypedefEnum() -> Cpp.TypedefEnum*;
fn GetUnnamedMember() -> Cpp.UnnamedMember*;

// --- use_of_library.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "library";

// This file has the declarations of the header, and none of the names that the
// library has for the types.
inline Cpp '''
void TakeAutoArg(Auto<'c'>* _Nonnull);
void TakeBoolArg(Bool<true>* _Nonnull);
void TakeClassArg(Box<S>* _Nonnull);
void TakeConstArg(Box<const S>* _Nonnull);
void TakeEnumArg(Enumerator<EnumClass::A>* _Nonnull);
void TakeFunctionArg(Auto<static_cast<int (*)(long)>(&Overloaded)>* _Nonnull);
void TakeExternC(CStruct* _Nonnull);
void TakeFunctionTypeArg(Box<S*(int, S&)>* _Nonnull);
void TakeIntArg(Array<int, 3>* _Nonnull);
void TakeMemberArg(Member<&S::x>* _Nonnull);
void TakeNullArg(Pointer<nullptr>* _Nonnull);
void TakePackArg(Pack<int, S*, EnumClass>* _Nonnull);
void TakePointerArg(Pointer<&global>* _Nonnull);
void TakePointerTypeArg(Box<S*>* _Nonnull);
void TakeSameAsFunction(struct SameAsFunction_* _Nonnull);
void TakeSpecializationMember(Array<S, 2>::Nested* _Nonnull);
void TakeTemplateArg(Template<Box>* _Nonnull);
void TakeTypedefClass(Unnamed* _Nonnull);
void TakeTypedefEnum(UnnamedEnum* _Nonnull);
void TakeUnnamedMember(decltype(S::unnamed)* _Nonnull);
''';

fn Use() {
  Cpp.TakeAutoArg(GetAutoArg());
  Cpp.TakeBoolArg(GetBoolArg());
  Cpp.TakeClassArg(GetClassArg());
  Cpp.TakeConstArg(GetConstArg());
  Cpp.TakeEnumArg(GetEnumArg());
  Cpp.TakeFunctionArg(GetFunctionArg());
  Cpp.TakeExternC(GetExternC());
  Cpp.TakeFunctionTypeArg(GetFunctionTypeArg());
  Cpp.TakeIntArg(GetIntArg());
  Cpp.TakeMemberArg(GetMemberArg());
  Cpp.TakeNullArg(GetNullArg());
  Cpp.TakePackArg(GetPackArg());
  Cpp.TakePointerArg(GetPointerArg());
  Cpp.TakePointerTypeArg(GetPointerTypeArg());
  Cpp.TakeSameAsFunction(GetSameAsFunction());
  Cpp.TakeSpecializationMember(GetSpecializationMember());
  Cpp.TakeTemplateArg(GetTemplateArg());
  Cpp.TakeTypedefClass(GetTypedefClass());
  Cpp.TakeTypedefEnum(GetTypedefEnum());
  Cpp.TakeUnnamedMember(GetUnnamedMember());
}

// --- fail_const_arg.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";
import library "library";

fn Use() -> Cpp.Box(Cpp.S)* {
  // CHECK:STDERR:        ╭─┤ fail_const_arg.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return GetConstArg();
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Cpp.Box*` to
  // CHECK:STDERR:        ·      ┃        `Cpp.Box*`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return GetConstArg();
}

// --- local.h

#pragma once

template <class T> struct Box {};
namespace {
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_local_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: local_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./local.h:[[@LINE+20]]:8
// CHECK:STDERR: ->     │ struct Local {};
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        · ┏━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ type that is local to a function or file`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_local_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: local_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./local.h:[[@LINE-15]]:27
// CHECK:STDERR: ->     │ template <class T> struct Box {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ type that is local to a function or file`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct Local {};
}
using LocalArg = Box<Local>;
inline auto Function() {
  // CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_local_types.carbon [InImport]
  // CHECK:STDERR:        │ ├── included from: local_types.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./local.h:[[@LINE+9]]:10
  // CHECK:STDERR: ->     │   struct InFunction {};
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        · ┏━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `use of imported C++ type that is local to a function or file`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  struct InFunction {};
  return InFunction();
}
using InFunction = decltype(Function());
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_use_of_local_types.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: local_types.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./local.h:[[@LINE+9]]:23
// CHECK:STDERR: ->     │ inline auto closure = [] {};
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ type that is local to a function or file`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline auto closure = [] {};
using Closure = decltype(closure);

// --- local_types.carbon
library "[[@TEST_NAME]]";

import Cpp library "local.h";

fn InNamespace() -> Cpp.Local*;
fn AsArg() -> Cpp.LocalArg*;
fn InFunction() -> Cpp.InFunction*;
fn Closure() -> Cpp.Closure*;

// --- fail_todo_use_of_local_types.carbon
library "[[@TEST_NAME]]";

import Cpp library "local.h";
import library "local_types";

alias A = InNamespace;
alias B = AsArg;
alias C = InFunction;
alias D = Closure;

// --- other_declarations.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_missing.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE+9]]:22
// CHECK:STDERR: ->     │ namespace N { struct S {}; }
// CHECK:STDERR:        ·                      ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
namespace N { struct S {}; }
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_missing.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE+19]]:27
// CHECK:STDERR: ->     │ template <class T> struct Box {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_missing.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE+9]]:27
// CHECK:STDERR: ->     │ template <class T> struct Box {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <class T> struct Box {};
struct Arg {};
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_missing.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE+9]]:26
// CHECK:STDERR: ->     │ template <auto F> struct Auto {};
// CHECK:STDERR:        ·                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <auto F> struct Auto {};
int Function(int);
using FunctionArg = Auto<&Function>;
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_missing.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE+9]]:42
// CHECK:STDERR: ->     │ template <class T> struct Outer { struct Nested {}; };
// CHECK:STDERR:        ·                                          ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <class T> struct Outer { struct Nested {}; };
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_missing.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE+19]]:8
// CHECK:STDERR: ->     │ struct Union {};
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        · ┏━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_other_template.carbon [InImport]
// CHECK:STDERR:        ├─┤ other_declarations.carbon:[[@LINE-37]]:27
// CHECK:STDERR: ->     │ template <class T> struct Box {};
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct Union {};
''';

fn InNamespace() -> Cpp.N.S*;
fn Specialization() -> Cpp.Box(i32)*;
fn SpecializationForClass() -> Cpp.Box(Cpp.Arg)*;
fn SpecializationForFunction() -> Cpp.FunctionArg*;
fn InSpecialization() -> Cpp.Outer(i32).Nested*;
fn UnionInOtherFile() -> Cpp.Union*;

// --- fail_todo_missing.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "other_declarations";

inline Cpp '''
namespace N { inline namespace V1 { struct S {}; } }
template <auto F> struct Auto {};
long Function(int);
template <class T> struct Outer {};
union Union {};
''';

alias A = InNamespace;
alias B = Specialization;
alias C = SpecializationForClass;
alias D = SpecializationForFunction;
alias E = InSpecialization;
alias F = UnionInOtherFile;

// --- fail_todo_other_template.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "other_declarations";

inline Cpp '''
template <int N> struct Box {};
''';

alias B = Specialization;
