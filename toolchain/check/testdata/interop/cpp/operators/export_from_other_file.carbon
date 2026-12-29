// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_from_other_file.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_from_other_file.carbon

// --- header.h

struct Num { int n; };
inline Num MakeNum() { return {1}; }
struct NoCopy { NoCopy(); NoCopy(const NoCopy&) = delete; };


template <class T, class U>
concept CanAdd = requires(T& t, U& u) { t + u; };
template <class T, class U>
concept CanAddAssign = requires(T& t, U& u) { t += u; };
template <class T, class U>
concept CanCompare = requires(T& t, U& u) { t == u; };

// --- x.carbon
library "[[@TEST_NAME]]";

base class X { var v: i32; }
class Box(T: type) { var element: T; }

// --- own.carbon
library "[[@TEST_NAME]]";

import library "x";
import Cpp library "header.h";

base class Own { var n: i32; }

// These are in the file of `Own` and not in that of `X`.
impl X as Core.AddWith(Own) where .Result = i32 {
  fn Op(self, unused other: Own) -> i32 { return self.v; }
}
impl X as Core.AddWith(Box(Own)) where .Result = i32 {
  fn Op(self, unused other: Box(Own)) -> i32 { return self.v; }
}
impl X as Core.AddWith(Own*) where .Result = Own {
  fn Op(self, unused other: Own*) -> Own { return {.n = self.v}; }
}
impl X as Core.AddAssignWith(Own) {
  fn Op(ref self, other: Own) { self.v = self.v + other.n; }
}
impl X as Core.EqWith(Own) {
  fn Equal(self, other: Own) -> bool { return self.v == other.n; }
  fn NotEqual(self, other: Own) -> bool { return self.v != other.n; }
}

class Fixed { extend base: Cpp.NoCopy; }
impl X as Core.AddWith(Fixed) where .Result = i32 {
  fn Op(self, unused other: Fixed) -> i32 { return self.v; }
}

// C++ code that doesn't include the header can't call this.
impl X as Core.SubWith(Own) where .Result = Cpp.Num {
  fn Op(unused self, unused other: Own) -> Cpp.Num { return Cpp.MakeNum(); }
}
// No C++ code can call this.
impl X as Core.MulWith(Own) where .Result = (i32, i32) {
  fn Op(self, other: Own) -> (i32, i32) { return (self.v, other.n); }
}

// --- third_file.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp library "header.h";

inline Cpp '''
using Carbon::Own;
using Carbon::X;

inline int Uses(X& x, const Own& own, Own* pointer,
                const Carbon::Box<Own>& box, const Carbon::Fixed& fixed) {
  x += own;
  return x + own + (x + box) + (x + fixed) + (x + pointer).n + (x - own).n +
         (x == own) + (x != own);
}

struct XDerived : X {};
struct OwnDerived : Own {};
struct ToOwn { operator Own() const; };

static_assert(CanAdd<X, Own>);
static_assert(CanAdd<const X, const Own>);
static_assert(CanAddAssign<X, const Own>);
static_assert(CanCompare<X, Own>);

static_assert(!CanAdd<X, OwnDerived>);
static_assert(!CanAdd<XDerived, Own>);
static_assert(!CanAdd<X, ToOwn>);
static_assert(!CanAdd<X, const Own*>);
static_assert(!CanAddAssign<const X, Own>);
static_assert(!CanCompare<Own, X>);
''';

// --- cpp_operators_in_third_file.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp library "header.h";

// These are as good for an `X` and an `Own`, so C++ uses them as if there were
// no impl.
inline Cpp '''
struct A {};
struct B {};
struct C {};

A operator+(const Carbon::X&, const Carbon::Own&);

template <class T, class U>
B operator-(const T&, const U&);

template <class T, class U>
  requires (sizeof(U) == sizeof(int))
C operator*(const T&, const U&);

A F(const Carbon::X& x, const Carbon::Own& own) { return x + own; }
B G(const Carbon::X& x, const Carbon::Own& own) { return x - own; }
C H(const Carbon::X& x, const Carbon::Own& own) { return x * own; }
''';

// --- type_declared_later.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp;

inline Cpp '''
template <class T, class U>
constexpr bool can_subtract = requires(T& t, U& u) { t - u; };
static_assert(!can_subtract<Carbon::X, Carbon::Own>);
''';

inline Cpp '''
#include "header.h"

inline int F(const Carbon::X& x, const Carbon::Own& own) {
  return (x - own).n;
}
''';

// --- fail_third_file_without_a_type.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_third_file_without_a_type.carbon:[[@LINE+29]]:56
// CHECK:STDERR: ->     │ void F(const Carbon::X& x, const Carbon::Own& own) { x - own; }
// CHECK:STDERR:        ·                                                      ━ ┳ ━━━
// CHECK:STDERR:        ·                                                        ┗━━┫ error: overload
// CHECK:STDERR:        ·                                                           ┃        resolution
// CHECK:STDERR:        ·                                                           ┃        selected
// CHECK:STDERR:        ·                                                           ┃        deleted
// CHECK:STDERR:        ·                                                           ┃        operator '-':
// CHECK:STDERR:        ·                                                           ┃        C++ can't
// CHECK:STDERR:        ·                                                           ┃        call this
// CHECK:STDERR:        ·                                                           ┃        operator of a
// CHECK:STDERR:        ·                                                           ┃        Carbon impl,
// CHECK:STDERR:        ·                                                           ┃        because this
// CHECK:STDERR:        ·                                                           ┃        file doesn't
// CHECK:STDERR:        ·                                                           ┃        declare `Num`
// CHECK:STDERR:        ·                                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ own.carbon
// CHECK:STDERR:        │ impl X as Core.SubWith(Own) where .Result = Cpp.Num {
// CHECK:STDERR:        ·                                                     ┬
// CHECK:STDERR:        ·                                                     ╰──┤ candidate function
// CHECK:STDERR:        ·                                                        │ [with T0 =
// CHECK:STDERR:        ·                                                        │ Carbon::Main::X, T1 =
// CHECK:STDERR:        ·                                                        │ Carbon::Main::Own, Ts =
// CHECK:STDERR:        ·                                                        │ <>] has been explicitly
// CHECK:STDERR:        ·                                                        │ deleted
// CHECK:STDERR:        ·                                                        │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void F(const Carbon::X& x, const Carbon::Own& own) { x - own; }
''';

// --- fail_third_file_uncallable.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp library "header.h";

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_third_file_uncallable.carbon:[[@LINE+26]]:56
// CHECK:STDERR: ->     │ void F(const Carbon::X& x, const Carbon::Own& own) { x * own; }
// CHECK:STDERR:        ·                                                      ━ ┳ ━━━
// CHECK:STDERR:        ·                                                        ┗━━┫ error: overload
// CHECK:STDERR:        ·                                                           ┃        resolution
// CHECK:STDERR:        ·                                                           ┃        selected
// CHECK:STDERR:        ·                                                           ┃        deleted
// CHECK:STDERR:        ·                                                           ┃        operator '*':
// CHECK:STDERR:        ·                                                           ┃        C++ can't
// CHECK:STDERR:        ·                                                           ┃        call this
// CHECK:STDERR:        ·                                                           ┃        operator of a
// CHECK:STDERR:        ·                                                           ┃        Carbon impl
// CHECK:STDERR:        ·                                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ own.carbon
// CHECK:STDERR:        │ impl X as Core.MulWith(Own) where .Result = (i32, i32) {
// CHECK:STDERR:        ·                                                        ┬
// CHECK:STDERR:        ·                                                        ╰──┤ candidate function
// CHECK:STDERR:        ·                                                           │ [with T0 =
// CHECK:STDERR:        ·                                                           │ Carbon::Main::X, T1
// CHECK:STDERR:        ·                                                           │ = Carbon::Main::Own,
// CHECK:STDERR:        ·                                                           │ Ts = <>] has been
// CHECK:STDERR:        ·                                                           │ explicitly deleted
// CHECK:STDERR:        ·                                                           │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void F(const Carbon::X& x, const Carbon::Own& own) { x * own; }
''';
