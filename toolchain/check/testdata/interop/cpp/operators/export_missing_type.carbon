// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_missing_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_missing_type.carbon

// --- num.h

struct Num { int n; };
inline Num MakeNum() { return {1}; }
using Fn = int (*)(int);
enum class E { A };
typedef struct { int n; } Unnamed;

// --- x.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

class X { var v: i32; }
class HasNum { var n: Cpp.Num; }
class Outer {
  var n: Cpp.Num;
  class Inner { var v: i32; }
}
base class HasVirtualFn {
  virtual fn F(unused self, unused n: Cpp.Num) {}
}
interface I(T: type) {}
class ImplsI {}
impl ImplsI as I(Cpp.Num) {}
class HasConstraint(T: I(Cpp.Num)) {}
class Other { var v: i32; }

impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(unused self, unused other: X) -> i32 { return 1; }
}
impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.Num) -> i32 { return 1; }
}
impl X as Core.AddWith(Cpp.Fn) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.Fn) -> i32 { return 1; }
}
impl X as Core.AddWith(HasNum) where .Result = i32 {
  fn Op(unused self, unused other: HasNum) -> i32 { return 1; }
}
impl X as Core.AddWith(Outer.Inner) where .Result = i32 {
  fn Op(unused self, unused other: Outer.Inner) -> i32 { return 1; }
}
impl X as Core.AddWith(Cpp.Unnamed) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.Unnamed) -> i32 { return 1; }
}
// C++ doesn't look into the class for a pointer.
impl X as Core.AddWith(HasVirtualFn*) where .Result = i32 {
  fn Op(unused self, unused other: HasVirtualFn*) -> i32 { return 1; }
}
impl X as Core.AddWith(HasConstraint(ImplsI)) where .Result = i32 {
  fn Op(unused self, unused other: HasConstraint(ImplsI)) -> i32 { return 1; }
}
impl X as Core.AddWith(HasNum*) where .Result = i32 {
  fn Op(unused self, unused other: HasNum*) -> i32 { return 1; }
}
impl X as Core.AddWith(Other*) where .Result = i32 {
  fn Op(unused self, unused other: Other*) -> i32 { return 1; }
}
impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(unused self, unused other: i32) -> i32 { return 1; }
}
impl X as Core.AddWith(bool) where .Result = Cpp.Num {
  fn Op(unused self, unused other: bool) -> Cpp.Num { return Cpp.MakeNum(); }
}

// --- without_the_types.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

// This file can't have the types of other operators of `X`. That is no error for
// these.
inline Cpp '''
inline int F(const Carbon::X& x, Carbon::Other* other) {
  return x + x + (x + 1) + (x + other);
}

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
static_assert(CanAdd<Carbon::X, int>);
// The operator for `bool` gives a `Num`. There is no conversion to `int`.
static_assert(!CanAdd<Carbon::X, bool>);
// This can be one of three pointers, and it is not known here which one.
static_assert(!CanAdd<Carbon::X, decltype(nullptr)>);
''';

// --- fail_without_the_type_of_the_result.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_without_the_type_of_the_result.carbon:[[@LINE+89]]:39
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
// CHECK:STDERR:        │ impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
// CHECK:STDERR:        ·                                                     ┬
// CHECK:STDERR:        ·                                                     ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                        │ viable: no known
// CHECK:STDERR:        ·                                                        │ conversion from 'bool'
// CHECK:STDERR:        ·                                                        │ to 'const
// CHECK:STDERR:        ·                                                        │ undeclared_type[64]'
// CHECK:STDERR:        ·                                                        │ for 1st argument
// CHECK:STDERR:        ·                                                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(Cpp.Fn) where .Result = i32 {
// CHECK:STDERR:        ·                                                    ┬
// CHECK:STDERR:        ·                                                    ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                       │ viable: no known
// CHECK:STDERR:        ·                                                       │ conversion from 'bool'
// CHECK:STDERR:        ·                                                       │ to 'int (*)(int)' for
// CHECK:STDERR:        ·                                                       │ 1st argument
// CHECK:STDERR:        ·                                                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(HasVirtualFn*) where .Result = i32 {
// CHECK:STDERR:        ·                                                           ┬
// CHECK:STDERR:        · ╭─────────────────────────────────────────────────────────╯
// CHECK:STDERR:        · │ candidate function not viable: no known conversion from 'bool' to
// CHECK:STDERR:        · │ 'Carbon::Main::HasVirtualFn * _Nonnull' for 1st argument
// CHECK:STDERR:        · │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(HasNum*) where .Result = i32 {
// CHECK:STDERR:        ·                                                     ┬
// CHECK:STDERR:        ·                                                     ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                        │ viable: no known
// CHECK:STDERR:        ·                                                        │ conversion from 'bool'
// CHECK:STDERR:        ·                                                        │ to 'undeclared_type *'
// CHECK:STDERR:        ·                                                        │ for 1st argument
// CHECK:STDERR:        ·                                                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl X as Core.AddWith(Other*) where .Result = i32 {
// CHECK:STDERR:        ·                                                    ┬
// CHECK:STDERR:        ·                                                    ╰──┤ candidate function not
// CHECK:STDERR:        ·                                                       │ viable: no known
// CHECK:STDERR:        ·                                                       │ conversion from 'bool'
// CHECK:STDERR:        ·                                                       │ to 'Carbon::Main::Other
// CHECK:STDERR:        ·                                                       │ * _Nonnull' for 1st
// CHECK:STDERR:        ·                                                       │ argument
// CHECK:STDERR:        ·                                                       │ [CppInteropParseNote]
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
// CHECK:STDERR:        ╷ ╭── imported from: fail_impl_for_class_with_cpp_base.carbon [InImport]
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

// --- with_the_types.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp library "num.h";

inline Cpp '''
inline int F(const Carbon::X& x) { return x + Num{1} + (x + true).n; }
inline int Twice(int n) { return 2 * n; }
// A function pointer would also convert to `bool`.
static_assert(__is_same(decltype(Carbon::X() + &Twice), int));
''';

// --- with_the_types_later.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp;

inline Cpp '''
inline int F(const Carbon::X& x) { return x + x; }
''';

inline Cpp '''
#include "num.h"
inline int G(const Carbon::X& x) { return x + Num{1} + (x + true).n; }
''';

// --- braces.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

class Z { var v: i32; }
class HasNumToo { var n: Cpp.Num; }
class One { var v: i32; }
class Two { var v: i32; }

impl Z as Core.AddAssignWith(HasNumToo) {
  fn Op(unused ref self, unused other: HasNumToo) {}
}
impl Z as Core.AddAssignWith(One) {
  fn Op(unused ref self, unused other: One) {}
}
impl Z as Core.SubAssignWith(Two) {
  fn Op(unused ref self, unused other: Two) {}
}
impl Z as Core.MulAssignWith(Cpp.E) {
  fn Op(unused ref self, unused other: Cpp.E) {}
}
impl Z as Core.MulAssignWith(i32) {
  fn Op(unused ref self, unused other: i32) {}
}

// --- braces_without_the_type.carbon
library "[[@TEST_NAME]]";

import library "braces";
import Cpp;

inline Cpp '''
template <class T>
concept CanAddBraces = requires(T& t) { t += {1}; };
template <class T>
concept CanAddNested = requires(T& t) { t += {{1}, nullptr}; };
template <class T>
concept CanSubBraces = requires(T& t) { t -= {1}; };
template <class T>
concept CanMulEmpty = requires(T& t) { t *= {}; };
struct ToOne { operator Carbon::One() const; };

// The braces can be for a `HasNumToo`, which this file can't have.
static_assert(!CanAddBraces<Carbon::Z>);
static_assert(!CanAddNested<Carbon::Z>);
static_assert(CanSubBraces<Carbon::Z>);
// These can be for the enumeration `E`.
static_assert(!CanMulEmpty<Carbon::Z>);
// Nothing else converts to that.
inline void F(Carbon::Z& z, const Carbon::One& one) {
  z += one;
  z += ToOne();
  z *= 1;
}
''';

// --- class_with_cpp_base.carbon
library "[[@TEST_NAME]]";

import Cpp library "num.h";

base class HasNumBase { extend base: Cpp.Num; }

// --- fail_impl_for_class_with_cpp_base.carbon
library "[[@TEST_NAME]]";

import library "class_with_cpp_base";
import Cpp;

class Y { var v: i32; }

impl Y as Core.AddWith(Y) where .Result = i32 {
  fn Op(unused self, unused other: Y) -> i32 { return 1; }
}
impl Y as Core.AddWith(HasNumBase) where .Result = i32 {
  fn Op(unused self, unused other: HasNumBase) -> i32 { return 1; }
}

// --- use_file_with_error.carbon
library "[[@TEST_NAME]]";

import library "impl_for_class_with_cpp_base";
import Cpp;

// The class `HasNumBase` has an error in the file of the operators, so this file
// can't have it either.
inline Cpp '''
inline int F(const Carbon::Y& y) { return y + y; }
''';
