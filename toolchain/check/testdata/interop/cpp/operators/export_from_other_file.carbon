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
struct ToNum { operator Num() const; };
template <class T> struct Vec { T element; };

template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };
template <class T, class U>
concept CanAddAssign = requires(T& t, const U& u) { t += u; };
template <class T>
concept CanAddAssignBraces = requires(T& t) { t += {1}; };

// --- x.carbon
library "[[@TEST_NAME]]";

base class X { var v: i32; }
base class Box(T: type) { var element: T; }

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
impl X as Core.AddWith(Cpp.Vec(Own)) where .Result = i32 {
  fn Op(self, unused other: Cpp.Vec(Own)) -> i32 { return self.v; }
}
impl X as Core.SubWith(Own*) where .Result = i32 {
  fn Op(self, unused other: Own*) -> i32 { return self.v; }
}
impl X as Core.AddAssignWith(Own) {
  fn Op(ref self, other: Own) { self.v = self.v + other.n; }
}
impl X as Core.EqWith(Own) {
  fn Equal(self, other: Own) -> bool { return self.v == other.n; }
}

// Another file can't have these. It doesn't include the header of `Num`.
impl X as Core.AddWith(Box(Own)*) where .Result = Cpp.Num {
  fn Op(unused self, unused other: Box(Own)*) -> Cpp.Num {
    return Cpp.MakeNum();
  }
}

// --- third_file.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp library "header.h";

inline Cpp '''
struct ToOwn { operator Carbon::Own() const; };
struct XDerived : Carbon::X {};
struct OwnDerived : Carbon::Own {};
struct BoxDerived : Carbon::Box<Carbon::Own> {};

inline int Uses(Carbon::X& x, const Carbon::Own& own, Carbon::Own* pointer,
                const XDerived& x_derived, const OwnDerived& derived,
                const Carbon::Box<Carbon::Own>& box,
                const BoxDerived& box_derived) {
  x += own;
  return x + own + (x_derived + own) + (x + derived) + (x + box) +
         (x + box_derived) + (x - pointer) +
         (x == own) + (own == x) + (x != own);
}

static_assert(CanAdd<Carbon::X, Carbon::Own>);
static_assert(CanAdd<Carbon::X, OwnDerived>);
static_assert(!CanAdd<Carbon::X, ToOwn>);
static_assert(!CanAddAssignBraces<Carbon::X>);
''';

// --- third_file_without_a_type.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp;

inline Cpp '''
inline int F(const Carbon::X& x, const Carbon::Own& own) { return x + own; }
''';

// --- derived_class_with_operator.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp library "header.h";

inline Cpp '''
struct FromOwn { FromOwn(const Carbon::Own&); };
struct XWithAdd : Carbon::X { int operator+(const FromOwn&) const; };

// A member of the derived class would hide one of `X`, but not a friend of
// `Own`. The first operand is better for one of them, and the second operand
// for the other one, so C++ finds the use ambiguous.
static_assert(CanAdd<XWithAdd, FromOwn>);
static_assert(!CanAdd<XWithAdd, Carbon::Own>);
''';

// --- fail_conversion_in_third_file.carbon
library "[[@TEST_NAME]]";

import library "x";
import library "own";
import Cpp;

// No operand is an `Own`, so C++ doesn't look for the friends of `Own`.
inline Cpp '''
struct ToOwn { operator Carbon::Own() const; };
// CHECK:STDERR:        ╭─┤ fail_conversion_in_third_file.carbon:[[@LINE+7]]:33
// CHECK:STDERR: ->     │ inline void F(Carbon::X& x) { x += ToOwn(); }
// CHECK:STDERR:        ·                               ━ ┳  ━━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: no viable overloaded '+='
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline void F(Carbon::X& x) { x += ToOwn(); }
''';
