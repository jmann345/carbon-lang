// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=--std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/concept_export_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/concept_export_holdout.carbon

// --- pkg_a.carbon
package PkgA;

interface HasGet {
  fn Get(self: Self) -> i32;
}

interface Marker {}

alias Gettable = HasGet;

// --- cross_package.carbon
library "[[@TEST_NAME]]";

import Cpp;
import PkgA;

class Val {
  var v: i32;
}
impl Val as PkgA.HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Val as PkgA.Marker {}

class GetOnly {
  var v: i32;
}
impl GetOnly as PkgA.HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

alias LocalGettable = PkgA.HasGet;

inline Cpp '''
static_assert(Carbon::PkgA::HasGet<Carbon::Val>);
static_assert(Carbon::PkgA::Gettable<Carbon::GetOnly>);
static_assert(Carbon::LocalGettable<Carbon::GetOnly>);
static_assert(!Carbon::PkgA::Marker<Carbon::GetOnly>);
template <Carbon::PkgA::Gettable T> constexpr int K() { return 1; }
template <Carbon::LocalGettable T> requires Carbon::PkgA::Marker<T>
constexpr int K() { return 2; }
static_assert(K<Carbon::Val>() == 2);
static_assert(K<Carbon::GetOnly>() == 1);
''';

// --- alias_named_like_interface.carbon
library "[[@TEST_NAME]]";

import Cpp;

namespace NS;
interface NS.HasGet {
  fn Get(self: Self) -> i32;
}
interface NS.Marker {}
alias HasGet = NS.HasGet;

class Val {
  var v: i32;
}
impl Val as NS.HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Val as NS.Marker {}

class GetOnly {
  var v: i32;
}
impl GetOnly as NS.HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
static_assert(Carbon::HasGet<Carbon::GetOnly>);
template <Carbon::NS::HasGet T> constexpr int L() { return 1; }
template <Carbon::HasGet T> requires Carbon::NS::Marker<T>
constexpr int L() { return 2; }
static_assert(L<Carbon::Val>() == 2);
static_assert(L<Carbon::GetOnly>() == 1);
''';

// --- generic_class_argument.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

class NoImpl {
  var v: i32;
}

class Box(T: type) {
  var t: T;
}
impl forall [T: HasGet] Box(T) as HasGet {
  fn Get(self: Self) -> i32 { return self.t.Get(); }
}

alias BoxBoxVal = Box(Box(Val));

inline Cpp '''
static_assert(Carbon::HasGet<Carbon::Box<Carbon::Val>>);
static_assert(!Carbon::HasGet<Carbon::Box<Carbon::NoImpl>>);
static_assert(!Carbon::HasGet<Carbon::Box<int>>);
static_assert(Carbon::HasGet<Carbon::BoxBoxVal>);
''';

// --- cpp_type_arguments.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct Point { int x; };
struct Fwd;
enum class Color { Red };
using PointAlias = Point;
''';

interface HasGet {
  fn Get(self: Self) -> i32;
}

impl Cpp.Point as HasGet {
  fn Get(self: Self) -> i32 { return self.x; }
}

inline Cpp '''
static_assert(Carbon::HasGet<PointAlias>);
static_assert(!Carbon::HasGet<Fwd>);
static_assert(!Carbon::HasGet<Color>);
''';

// --- constraint_checked_from_carbon_call.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

class NoImpl {
  var v: i32;
}

inline Cpp '''
template <typename T> requires Carbon::HasGet<T> int Score(T) { return 1; }
template <typename T> int Score(T) { return 0; }
''';

fn Run() -> i32 {
  var v: Val = {.v = 1};
  var n: NoImpl = {.v = 2};
  return Cpp.Score(v) + Cpp.Score(n);
}
