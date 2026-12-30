// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_missing_result_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_missing_result_type.carbon

// --- num.h

struct Num { int n; };
inline Num MakeNum() { return {1}; }
using NumFn = int (*)(Num);
typedef void (*NoReturnFn)() __attribute__((noreturn));

// --- x.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

class X { var v: i32; }

impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(unused self, unused other: X) -> i32 { return 1; }
}
impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(unused self, unused other: i32) -> i32 { return 1; }
}
impl X as Core.AddWith(bool) where .Result = Cpp.Num {
  fn Op(unused self, unused other: bool) -> Cpp.Num { return Cpp.MakeNum(); }
}

// --- function_pointers.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

class Y { var v: i32; }

impl Y as Core.AddWith(Y) where .Result = i32 {
  fn Op(unused self, unused other: Y) -> i32 { return 1; }
}
impl Y as Core.AddWith(i32) where .Result = Cpp.NumFn {
  fn Op(self, other: i32) -> Cpp.NumFn;
}
impl Y as Core.AddWith(bool) where .Result = Cpp.NoReturnFn {
  fn Op(self, other: bool) -> Cpp.NoReturnFn;
}

// --- without_the_function_pointers.carbon
library "[[@TEST_NAME]]";

import library "function_pointers";
import Cpp;

inline Cpp '''
inline int F(const Carbon::Y& y) { return y + y; }

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
static_assert(!CanAdd<Carbon::Y, int>);
static_assert(!CanAdd<Carbon::Y, bool>);
''';

// --- without_the_type.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

// The result of another operator of `X` is no error for these.
inline Cpp '''
inline int F(const Carbon::X& x) { return x + x + (x + 1); }

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
static_assert(CanAdd<Carbon::X, int>);
// The operator for `bool` gives a `Num`. There is no conversion to `int`.
static_assert(!CanAdd<Carbon::X, bool>);
''';

// --- without_the_type_after_carbon_use.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

// This imports all operators of `X`, also the one with the missing type.
fn InCarbon(x: X) -> i32 { return x + x; }

inline Cpp '''
inline int F(const Carbon::X& x) { return x + x + (x + 1); }

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
static_assert(!CanAdd<Carbon::X, bool>);
''';

// --- fail_use_without_the_type.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_use_without_the_type.carbon:[[@LINE+44]]:39
// CHECK:STDERR: ->     │ inline void F(const Carbon::X& x) { x + true; }
// CHECK:STDERR:        ·                                     ━ ┳ ━━━━
// CHECK:STDERR:        ·                                       ┗━━┫ error: overload resolution selected
// CHECK:STDERR:        ·                                          ┃        deleted operator '+': C++
// CHECK:STDERR:        ·                                          ┃        can't call this operator of a
// CHECK:STDERR:        ·                                          ┃        Carbon impl, because this file
// CHECK:STDERR:        ·                                          ┃        doesn't declare `Num`
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ x.carbon
// CHECK:STDERR:        │ impl X as Core.AddWith(X) where .Result = i32 {
// CHECK:STDERR:        ·                                               ┬
// CHECK:STDERR:        ·                                               ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                  │ viable: no known conversion
// CHECK:STDERR:        ·                                                  │ from 'bool' to 'const
// CHECK:STDERR:        ·                                                  │ Carbon::Main::X' for 1st
// CHECK:STDERR:        ·                                                  │ argument
// CHECK:STDERR:        ·                                                  │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(i32) where .Result = i32 {
// CHECK:STDERR:        ·                                                 ┬
// CHECK:STDERR:        ·                                                 ╰──┤ candidate function
// CHECK:STDERR:        ·                                                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(bool) where .Result = Cpp.Num {
// CHECK:STDERR:        ·                                                      ┬
// CHECK:STDERR:        ·                                                      ╰──┤ candidate function has
// CHECK:STDERR:        ·                                                         │ been explicitly
// CHECK:STDERR:        ·                                                         │ deleted
// CHECK:STDERR:        ·                                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_result_with_an_error.carbon [InImport]
// CHECK:STDERR:        │ ├── included from: class_with_cpp_base.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./num.h:2:8
// CHECK:STDERR: ->     │ struct Num { int n; };
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        · ┏━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use of imported C++ declaration with no corresponding local import`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void F(const Carbon::X& x) { x + true; }
''';

// --- with_the_type_later.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

inline Cpp '''
inline int F(const Carbon::X& x) { return x + x; }
''';

inline Cpp '''
#include "num.h"
inline int G(const Carbon::X& x) { return (x + true).n; }
''';

// --- same_signature.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

base class A { var v: i32; }
class B { extend base: A; }
class Z { var v: i32; }

// C++ has one type for `A*` and `Core.Optional(A*)`. It can only call the second
// operator, because it has no tuples.
impl Z as Core.AddWith(A*) where .Result = (Cpp.Num, i32) {
  fn Op(self, other: A*) -> (Cpp.Num, i32);
}
impl Z as Core.AddWith(Core.Optional(A*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(A*)) -> i32 { return 1; }
}
impl Z as Core.AddWith(bool) where .Result = i32 {
  fn Op(unused self, unused other: bool) -> i32 { return 1; }
}

// Of these, C++ has the first one, whether it can call the second one or not.
impl Z as Core.SubWith(A) where .Result = i32 {
  fn Op(unused self, unused other: A) -> i32 { return 1; }
}
impl Z as Core.SubWith(const A) where .Result = Cpp.Num {
  fn Op(self, other: const A) -> Cpp.Num;
}

inline Cpp '''
inline int F(const Carbon::Z& z, Carbon::B& b) { return (z + &b) + (z - b); }
''';

// --- same_signature_without_the_type.carbon
library "[[@TEST_NAME]]";

import library "same_signature";
import Cpp;

// This file can't tell that C++ has no type for a result. So these are errors,
// and C++ doesn't convert the pointer to `bool`.
inline Cpp '''
template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
static_assert(!CanAdd<Carbon::Z, Carbon::A*>);
static_assert(!CanAdd<Carbon::Z, Carbon::B*>);
static_assert(CanAdd<Carbon::Z, bool>);

inline int F(const Carbon::Z& z, Carbon::B& b) { return (z + true) + (z - b); }
''';

// --- class_with_cpp_base.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

base class HasNumBase { extend base: Cpp.Num; }

// --- fail_result_with_an_error.carbon
library "[[@TEST_NAME]]";

import library "class_with_cpp_base";
import Cpp;

class Y { var v: i32; }

impl Y as Core.AddWith(Y) where .Result = i32 {
  fn Op(unused self, unused other: Y) -> i32 { return 1; }
}
impl Y as Core.AddWith(i32) where .Result = HasNumBase* {
  fn Op(self, other: i32) -> HasNumBase*;
}

// --- use_file_with_error.carbon
library "[[@TEST_NAME]]";

import library "result_with_an_error";
import Cpp;

// The class `HasNumBase` has an error in the file of the operators, so this file
// can't have it either.
inline Cpp '''
inline int F(const Carbon::Y& y) { return y + y; }
''';
