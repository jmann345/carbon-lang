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

class HasNum {
  class Inner { var n: Cpp.Num; }
  var n: Cpp.Num;
}
base class Base { var n: Cpp.Num; }
class Box(T: type) { var x: T*; }
class BoxWithInt(T: type, N: i32) { var x: T*; }
class BoxWithFloat(T: type, F: f64) { var x: T*; }
class Outer(T: type) {
  class Inner { var x: T*; }
}
namespace NS;
class NS.InNamespace { var n: Cpp.Num; }

class A(N: i32) {}
class Z { var v: i32; }

// C++ has one type for `A(N)` and `const A(N)`, and uses the operator for `A(N)`
// if it can call it. It has no type for these results.
impl Z as Core.AddWith(A(0)) where .Result = (Cpp.Num, i32) {
  fn Op(self, other: A(0)) -> (Cpp.Num, i32);
}
impl Z as Core.AddWith(const A(0)) where .Result = i32 {
  fn Op(self, other: const A(0)) -> i32;
}
impl Z as Core.AddWith(A(1)) where .Result = (Cpp.Num, i32)* {
  fn Op(self, other: A(1)) -> (Cpp.Num, i32)*;
}
impl Z as Core.AddWith(const A(1)) where .Result = i32 {
  fn Op(self, other: const A(1)) -> i32;
}
impl Z as Core.AddWith(A(2)) where .Result = {.a: Cpp.Num} {
  fn Op(self, other: A(2)) -> {.a: Cpp.Num};
}
impl Z as Core.AddWith(const A(2)) where .Result = i32 {
  fn Op(self, other: const A(2)) -> i32;
}
impl Z as Core.AddWith(A(3)) where .Result = Box((Cpp.Num, i32))* {
  fn Op(self, other: A(3)) -> Box((Cpp.Num, i32))*;
}
impl Z as Core.AddWith(const A(3)) where .Result = i32 {
  fn Op(self, other: const A(3)) -> i32;
}
impl Z as Core.AddWith(A(4)) where .Result = BoxWithFloat(Cpp.Num, 1.5)* {
  fn Op(self, other: A(4)) -> BoxWithFloat(Cpp.Num, 1.5)*;
}
impl Z as Core.AddWith(const A(4)) where .Result = i32 {
  fn Op(self, other: const A(4)) -> i32;
}
impl Z as Core.AddWith(A(5)) where .Result = Outer(Cpp.Num).Inner* {
  fn Op(self, other: A(5)) -> Outer(Cpp.Num).Inner*;
}
impl Z as Core.AddWith(const A(5)) where .Result = i32 {
  fn Op(self, other: const A(5)) -> i32;
}
impl Z as Core.AddWith(A(6)) where .Result = partial Base* {
  fn Op(self, other: A(6)) -> partial Base*;
}
impl Z as Core.AddWith(const A(6)) where .Result = i32 {
  fn Op(self, other: const A(6)) -> i32;
}

// It has one for each of these.
impl Z as Core.AddWith(A(10)) where .Result = Cpp.Num* {
  fn Op(self, other: A(10)) -> Cpp.Num*;
}
impl Z as Core.AddWith(const A(10)) where .Result = i32 {
  fn Op(self, other: const A(10)) -> i32;
}
impl Z as Core.AddWith(A(11)) where .Result = const Cpp.Num* {
  fn Op(self, other: A(11)) -> const Cpp.Num*;
}
impl Z as Core.AddWith(const A(11)) where .Result = i32 {
  fn Op(self, other: const A(11)) -> i32;
}
impl Z as Core.AddWith(A(12)) where .Result = Cpp.NumFn {
  fn Op(self, other: A(12)) -> Cpp.NumFn;
}
impl Z as Core.AddWith(const A(12)) where .Result = i32 {
  fn Op(self, other: const A(12)) -> i32;
}
impl Z as Core.AddWith(A(13)) where .Result = HasNum {
  fn Op(self, other: A(13)) -> HasNum;
}
impl Z as Core.AddWith(const A(13)) where .Result = i32 {
  fn Op(self, other: const A(13)) -> i32;
}
impl Z as Core.AddWith(A(14)) where .Result = Box(Cpp.Num)* {
  fn Op(self, other: A(14)) -> Box(Cpp.Num)*;
}
impl Z as Core.AddWith(const A(14)) where .Result = i32 {
  fn Op(self, other: const A(14)) -> i32;
}
impl Z as Core.AddWith(A(15)) where .Result = Box(Box(Cpp.Num))* {
  fn Op(self, other: A(15)) -> Box(Box(Cpp.Num))*;
}
impl Z as Core.AddWith(const A(15)) where .Result = i32 {
  fn Op(self, other: const A(15)) -> i32;
}
impl Z as Core.AddWith(A(16)) where .Result = BoxWithInt(Cpp.Num, 3)* {
  fn Op(self, other: A(16)) -> BoxWithInt(Cpp.Num, 3)*;
}
impl Z as Core.AddWith(const A(16)) where .Result = i32 {
  fn Op(self, other: const A(16)) -> i32;
}
impl Z as Core.AddWith(A(17)) where .Result = HasNum.Inner* {
  fn Op(self, other: A(17)) -> HasNum.Inner*;
}
impl Z as Core.AddWith(const A(17)) where .Result = i32 {
  fn Op(self, other: const A(17)) -> i32;
}
impl Z as Core.AddWith(A(18)) where .Result = NS.InNamespace* {
  fn Op(self, other: A(18)) -> NS.InNamespace*;
}
impl Z as Core.AddWith(const A(18)) where .Result = i32 {
  fn Op(self, other: const A(18)) -> i32;
}

// --- same_signature_with_the_type.carbon
library "[[@TEST_NAME]]";

import library "same_signature";
import Cpp library "num.h";

inline Cpp '''
template <int N>
constexpr bool AddsToInt = requires(const Carbon::Z& z, const Carbon::A<N>& a) {
  requires __is_same(decltype(z + a), int);
};
static_assert(AddsToInt<0>);
static_assert(AddsToInt<1>);
static_assert(AddsToInt<2>);
static_assert(AddsToInt<3>);
static_assert(AddsToInt<4>);
static_assert(AddsToInt<5>);
static_assert(AddsToInt<6>);
static_assert(!AddsToInt<10>);
static_assert(!AddsToInt<11>);
static_assert(!AddsToInt<12>);
static_assert(!AddsToInt<13>);
static_assert(!AddsToInt<14>);
static_assert(!AddsToInt<15>);
static_assert(!AddsToInt<16>);
static_assert(!AddsToInt<17>);
static_assert(!AddsToInt<18>);
''';

// --- same_signature_without_the_type.carbon
library "[[@TEST_NAME]]";

import library "same_signature";
import Cpp;

inline Cpp '''
template <int N>
constexpr bool AddsToInt = requires(const Carbon::Z& z, const Carbon::A<N>& a) {
  requires __is_same(decltype(z + a), int);
};
static_assert(AddsToInt<0>);
static_assert(AddsToInt<1>);
static_assert(AddsToInt<2>);
static_assert(AddsToInt<3>);
static_assert(AddsToInt<4>);
static_assert(AddsToInt<5>);
static_assert(AddsToInt<6>);
static_assert(!AddsToInt<10>);
static_assert(!AddsToInt<11>);
static_assert(!AddsToInt<12>);
static_assert(!AddsToInt<13>);
static_assert(!AddsToInt<14>);
static_assert(!AddsToInt<15>);
static_assert(!AddsToInt<16>);
static_assert(!AddsToInt<17>);
static_assert(!AddsToInt<18>);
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
