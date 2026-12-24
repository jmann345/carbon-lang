// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=--std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/concept_export.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/concept_export.carbon

// --- interface.carbon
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
static_assert(Carbon::HasGet<Carbon::Val>);
static_assert(!Carbon::HasGet<Carbon::NoImpl>);
static_assert(!Carbon::HasGet<int>);
''';

// --- selects_specialization.carbon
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

inline Cpp '''
template <typename T> struct Sel { static constexpr int value = 0; };
template <Carbon::HasGet T> struct Sel<T> { static constexpr int value = 1; };
static_assert(Sel<Carbon::Val>::value == 1);
static_assert(Sel<int>::value == 0);
template <typename T> requires Carbon::HasGet<T> int Pick() { return 1; }
template <typename T> int Pick() { return 0; }
inline int UsePick() { return Pick<Carbon::Val>() + Pick<int>(); }
''';

// --- impl_for_cpp_type.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct Point { int x; };
struct Other { int y; };
''';

interface HasGet {
  fn Get(self: Self) -> i32;
}

impl Cpp.Point as HasGet {
  fn Get(self: Self) -> i32 { return self.x; }
}

inline Cpp '''
static_assert(Carbon::HasGet<Point>);
static_assert(!Carbon::HasGet<Other>);
''';

// --- two_interface_alias.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}
interface HasSet {
  fn Set(ref self: Self, v: i32);
}
alias GetAndSet = HasGet & HasSet;

class Both {
  var v: i32;
}
impl Both as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Both as HasSet {
  fn Set(ref self: Self, v: i32) { self.v = v; }
}

class OnlyGet {
  var v: i32;
}
impl OnlyGet as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
static_assert(Carbon::GetAndSet<Carbon::Both>);
static_assert(!Carbon::GetAndSet<Carbon::OnlyGet>);
''';

// --- named_constraint.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}
interface HasSet {
  fn Set(ref self: Self, v: i32);
}
interface Marker {}

constraint Gets {
  extend require impls HasGet;
}
constraint GetAndSet {
  require impls HasGet;
  require Self impls HasSet;
}
constraint GetSetMark {
  extend require impls GetAndSet;
  require impls Marker;
}
constraint GetTwice {
  require impls GetAndSet;
  require impls Gets;
}
constraint Empty {}
alias GetSetAlias = GetAndSet;
alias GetSetAndMark = GetAndSet & Marker;

class OnlyGet {
  var v: i32;
}
impl OnlyGet as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

class Both {
  var v: i32;
}
impl Both as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Both as HasSet {
  fn Set(ref self: Self, v: i32) { self.v = v; }
}

class All {
  var v: i32;
}
impl All as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl All as HasSet {
  fn Set(ref self: Self, v: i32) { self.v = v; }
}
impl All as Marker {}

inline Cpp '''
static_assert(Carbon::Gets<Carbon::OnlyGet>);
static_assert(!Carbon::Gets<int>);
static_assert(Carbon::GetAndSet<Carbon::Both>);
static_assert(!Carbon::GetAndSet<Carbon::OnlyGet>);
static_assert(Carbon::GetSetMark<Carbon::All>);
static_assert(!Carbon::GetSetMark<Carbon::Both>);
static_assert(Carbon::GetSetAlias<Carbon::Both>);
static_assert(Carbon::GetSetAndMark<Carbon::All>);
static_assert(!Carbon::GetSetAndMark<Carbon::Both>);
static_assert(Carbon::GetTwice<Carbon::Both>);
static_assert(!Carbon::GetTwice<Carbon::OnlyGet>);
static_assert(Carbon::Empty<int>);

template <Carbon::HasGet T> constexpr int F() { return 1; }
template <Carbon::GetAndSet T> constexpr int F() { return 2; }
template <Carbon::GetSetMark T> constexpr int F() { return 3; }
static_assert(F<Carbon::OnlyGet>() == 1);
static_assert(F<Carbon::Both>() == 2);
static_assert(F<Carbon::All>() == 3);

template <Carbon::Gets T> constexpr int G() { return 1; }
template <Carbon::GetSetAndMark T> constexpr int G() { return 2; }
static_assert(G<Carbon::OnlyGet>() == 1);
static_assert(G<Carbon::All>() == 2);

template <Carbon::GetTwice T> constexpr int K() { return 1; }
template <Carbon::GetSetMark T> constexpr int K() { return 2; }
static_assert(K<Carbon::Both>() == 1);
static_assert(K<Carbon::All>() == 2);
''';

// --- fail_todo_named_constraint_unsupported.carbon
library "[[@TEST_NAME]]";

import Cpp;

// TODO: A named constraint that requires something of another type, or with
// a rewrite, is not a concept yet.

interface HasGet {
  fn Get(self: Self) -> i32;
}
interface HasN {
  let N: type;
}

class Wrap(T: type) {}

constraint WrapGets {
  require Wrap(Self) impls HasGet;
}
constraint HasIntN {
  require impls HasN where .N = i32;
}
constraint UsesWrapGets {
  extend require impls WrapGets;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+30]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::WrapGets<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+22]]:24
// CHECK:STDERR:        │ constraint WrapGets {
// CHECK:STDERR:        ·                     ┬
// CHECK:STDERR:        ·                     ╰──┤ 'WrapGets' has been explicitly marked deleted here
// CHECK:STDERR:        ·                        │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::WrapGets<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+8]]:36
// CHECK:STDERR: ->     │ static_assert(!Carbon::WrapGets<int>);
// CHECK:STDERR:        ·                                 ━━╸╻
// CHECK:STDERR:        ·                                    ┗━━┫ error: expected '(' for function-style
// CHECK:STDERR:        ·                                       ┃        cast or type construction
// CHECK:STDERR:        ·                                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::WrapGets<int>);
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+37]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE-9]]:37
// CHECK:STDERR: ->     │ static_assert(!Carbon::WrapGets<int>);
// CHECK:STDERR:        ·                                     ┳
// CHECK:STDERR:        ·                                     ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                        ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+22]]:24
// CHECK:STDERR:        │ constraint HasIntN {
// CHECK:STDERR:        ·                    ┬
// CHECK:STDERR:        ·                    ╰──┤ 'HasIntN' has been explicitly marked deleted here
// CHECK:STDERR:        ·                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+8]]:35
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                                ━━╸╻
// CHECK:STDERR:        ·                                   ┗━━┫ error: expected '(' for function-style
// CHECK:STDERR:        ·                                      ┃        cast or type construction
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+46]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::UsesWrapGets<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE-9]]:36
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                                    ┳
// CHECK:STDERR:        ·                                    ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+31]]:24
// CHECK:STDERR:        │ constraint UsesWrapGets {
// CHECK:STDERR:        ·                         ┬
// CHECK:STDERR:        ·                         ╰──┤ 'UsesWrapGets' has been explicitly marked deleted
// CHECK:STDERR:        ·                            │ here
// CHECK:STDERR:        ·                            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::UsesWrapGets<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+16]]:40
// CHECK:STDERR: ->     │ static_assert(!Carbon::UsesWrapGets<int>);
// CHECK:STDERR:        ·                                     ━━╸╻
// CHECK:STDERR:        ·                                        ┗━━┫ error: expected '(' for
// CHECK:STDERR:        ·                                           ┃        function-style cast or type
// CHECK:STDERR:        ·                                           ┃        construction
// CHECK:STDERR:        ·                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_unsupported.carbon:[[@LINE+7]]:41
// CHECK:STDERR: ->     │ static_assert(!Carbon::UsesWrapGets<int>);
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::UsesWrapGets<int>);
''';

// --- facet_type_alias.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}
alias Gettable = HasGet;

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
static_assert(Carbon::Gettable<Carbon::Val>);
''';

// --- other_library.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "interface";

inline Cpp '''
static_assert(Carbon::HasGet<Carbon::Val>);
static_assert(!Carbon::HasGet<Carbon::NoImpl>);
''';

// --- named_constraint_other_library.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "named_constraint";

inline Cpp '''
static_assert(Carbon::GetAndSet<Carbon::Both>);
static_assert(!Carbon::GetSetMark<Carbon::Both>);
template <Carbon::HasGet T> constexpr int H() { return 1; }
template <Carbon::GetSetMark T> constexpr int H() { return 2; }
static_assert(H<Carbon::Both>() == 1);
static_assert(H<Carbon::All>() == 2);
''';

// --- named_constraint_holdout.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}
interface HasSet {
  fn Set(ref self: Self, v: i32);
}

constraint GetAndSetAsType {
  require impls HasGet;
  require (Self as type) impls HasSet;
}

constraint Later;
constraint Later {
  require impls HasGet;
}

class OnlyGet {
  var v: i32;
}
impl OnlyGet as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

class Both {
  var v: i32;
}
impl Both as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Both as HasSet {
  fn Set(ref self: Self, v: i32) { self.v = v; }
}

inline Cpp '''
static_assert(Carbon::GetAndSetAsType<Carbon::Both>);
static_assert(!Carbon::GetAndSetAsType<Carbon::OnlyGet>);
static_assert(Carbon::Later<Carbon::OnlyGet>);
static_assert(!Carbon::Later<int>);
template <Carbon::HasGet T> constexpr int F() { return 1; }
template <Carbon::GetAndSetAsType T> constexpr int F() { return 2; }
static_assert(F<Carbon::OnlyGet>() == 1);
static_assert(F<Carbon::Both>() == 2);
''';

// --- fail_todo_named_constraint_holdout_unsupported.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}
interface HasNested {
  let Nested: type;
}

constraint NestedGets {
  extend require impls HasNested;
  require Self.(Nested) impls HasGet;
}

constraint NeverDefined;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+30]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::NestedGets<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+22]]:24
// CHECK:STDERR:        │ constraint NestedGets {
// CHECK:STDERR:        ·                       ┬
// CHECK:STDERR:        ·                       ╰──┤ 'NestedGets' has been explicitly marked deleted here
// CHECK:STDERR:        ·                          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::NestedGets<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+8]]:38
// CHECK:STDERR: ->     │ static_assert(!Carbon::NestedGets<int>);
// CHECK:STDERR:        ·                                   ━━╸╻
// CHECK:STDERR:        ·                                      ┗━━┫ error: expected '(' for function-style
// CHECK:STDERR:        ·                                         ┃        cast or type construction
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::NestedGets<int>);
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+46]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::NeverDefined<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE-9]]:39
// CHECK:STDERR: ->     │ static_assert(!Carbon::NestedGets<int>);
// CHECK:STDERR:        ·                                       ┳
// CHECK:STDERR:        ·                                       ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+31]]:24
// CHECK:STDERR:        │ constraint NeverDefined;
// CHECK:STDERR:        ·                        ┬
// CHECK:STDERR:        ·                        ╰──┤ 'NeverDefined' has been explicitly marked deleted
// CHECK:STDERR:        ·                           │ here
// CHECK:STDERR:        ·                           │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::NeverDefined<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+16]]:40
// CHECK:STDERR: ->     │ static_assert(!Carbon::NeverDefined<int>);
// CHECK:STDERR:        ·                                     ━━╸╻
// CHECK:STDERR:        ·                                        ┗━━┫ error: expected '(' for
// CHECK:STDERR:        ·                                           ┃        function-style cast or type
// CHECK:STDERR:        ·                                           ┃        construction
// CHECK:STDERR:        ·                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_named_constraint_holdout_unsupported.carbon:[[@LINE+7]]:41
// CHECK:STDERR: ->     │ static_assert(!Carbon::NeverDefined<int>);
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::NeverDefined<int>);
''';

// --- named_constraint_import_walk.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "named_constraint";

inline Cpp '''
static_assert(!Carbon::GetTwice<Carbon::OnlyGet>);
static_assert(Carbon::GetTwice<Carbon::Both>);
template <Carbon::GetTwice T> constexpr int K() { return 1; }
template <Carbon::GetSetMark T> constexpr int K() { return 2; }
static_assert(K<Carbon::Both>() == 1);
static_assert(K<Carbon::All>() == 2);
static_assert(Carbon::Empty<int>);
''';

// --- blanket_impl.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface Marker {
  fn Mark(self: Self) -> i32;
}

interface HasGet {
  fn Get(self: Self) -> i32;
}

impl forall [T: Marker] T as HasGet {
  fn Get(self: Self) -> i32 { return self.Mark(); }
}

class Marked {
  var v: i32;
}
impl Marked as Marker {
  fn Mark(self: Self) -> i32 { return self.v; }
}

class Unmarked {}

inline Cpp '''
static_assert(Carbon::HasGet<Carbon::Marked>);
static_assert(!Carbon::HasGet<Carbon::Unmarked>);
static_assert(Carbon::Marker<Carbon::Marked>);
''';

// --- subsumption.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

interface HasSet {
  fn Set(ref self: Self, v: i32);
}

interface Marker {}

alias Gettable = HasGet;

alias GetAndSet = HasGet & HasSet;

class Both {
  var v: i32;
}
impl Both as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Both as HasSet {
  fn Set(ref self: Self, v: i32) { self.v = v; }
}
impl Both as Marker {}

class GetOnly {
  var v: i32;
}
impl GetOnly as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
template <typename T> requires Carbon::HasGet<T> constexpr int K() { return 1; }
template <typename T> requires Carbon::Gettable<T> && Carbon::Marker<T>
constexpr int K() { return 2; }
static_assert(K<Carbon::Both>() == 2);
static_assert(K<Carbon::GetOnly>() == 1);

template <Carbon::HasGet T> constexpr int F() { return 1; }
template <Carbon::GetAndSet T> constexpr int F() { return 2; }
static_assert(F<Carbon::Both>() == 2);
static_assert(F<Carbon::GetOnly>() == 1);
''';

// --- fail_todo_template_constraint.carbon
library "[[@TEST_NAME]]";

import Cpp;

// TODO: How a template constraint maps to a C++ concept is undecided.

template constraint HasGetShape {
  fn Get(self) -> i32;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_template_constraint.carbon:[[@LINE+39]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasGetShape<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_template_constraint.carbon:[[@LINE+31]]:24
// CHECK:STDERR:        │ template constraint HasGetShape {
// CHECK:STDERR:        ·                                 ┬
// CHECK:STDERR:        ·                                 ╰──┤ 'HasGetShape' has been explicitly marked
// CHECK:STDERR:        ·                                    │ deleted here
// CHECK:STDERR:        ·                                    │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasGetShape<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_template_constraint.carbon:[[@LINE+16]]:39
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasGetShape<int>);
// CHECK:STDERR:        ·                                    ━━╸╻
// CHECK:STDERR:        ·                                       ┗━━┫ error: expected '(' for
// CHECK:STDERR:        ·                                          ┃        function-style cast or type
// CHECK:STDERR:        ·                                          ┃        construction
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_template_constraint.carbon:[[@LINE+7]]:40
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasGetShape<int>);
// CHECK:STDERR:        ·                                        ┳
// CHECK:STDERR:        ·                                        ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::HasGetShape<int>);
''';

// --- fail_todo_rewrite_constraint.carbon
library "[[@TEST_NAME]]";

import Cpp;

// TODO: A facet type with a rewrite, such as `where .N = i32`, should be a
// concept that also checks the associated constant.

interface HasN {
  let N: type;
}

alias HasIntN = HasN where .N = i32;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_rewrite_constraint.carbon:[[@LINE+37]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_rewrite_constraint.carbon:[[@LINE+29]]:24
// CHECK:STDERR:        │ alias HasIntN = HasN where .N = i32;
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ 'HasIntN' has been explicitly marked deleted here
// CHECK:STDERR:        ·          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_rewrite_constraint.carbon:[[@LINE+15]]:35
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                                ━━╸╻
// CHECK:STDERR:        ·                                   ┗━━┫ error: expected '(' for function-style
// CHECK:STDERR:        ·                                      ┃        cast or type construction
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_rewrite_constraint.carbon:[[@LINE+7]]:36
// CHECK:STDERR: ->     │ static_assert(!Carbon::HasIntN<int>);
// CHECK:STDERR:        ·                                    ┳
// CHECK:STDERR:        ·                                    ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::HasIntN<int>);
''';

// --- alias_before_interface.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

interface Marker {}

alias Gettable = HasGet;

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}
impl Val as Marker {}

inline Cpp '''
static_assert(Carbon::Gettable<Carbon::Val>);
template <Carbon::Gettable T> constexpr int L() { return 1; }
template <Carbon::HasGet T> requires Carbon::Marker<T>
constexpr int L() { return 2; }
static_assert(L<Carbon::Val>() == 2);
''';

// --- unusual_arguments.carbon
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

inline Cpp '''
struct P { int x; };
static_assert(!Carbon::HasGet<const Carbon::Val>);
static_assert(!Carbon::HasGet<Carbon::Val&>);
static_assert(!Carbon::HasGet<int P::*>);
static_assert(!Carbon::HasGet<int[]>);
static_assert(!Carbon::HasGet<void>);
''';

// --- impl_after_first_query.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
}

inline Cpp '''
static_assert(!Carbon::HasGet<Carbon::Val>);
''';

impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
static_assert(!Carbon::HasGet<Carbon::Val>);
''';

fn UseGet[T: HasGet](x: T) -> i32 { return x.Get(); }

fn Run() -> i32 {
  var v: Val = {.v = 1};
  return UseGet(v);
}

// --- fail_todo_interface_in_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

// TODO: A C++ concept cannot be a class member, so an interface or an alias
// declared in a class needs a concept in an enclosing namespace.

class Outer {
  interface Inner {
    fn F(self: Self) -> i32;
  }
  alias InnerInClass = Inner;
}

alias InnerAlias = Outer.Inner;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+31]]:31
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::Inner<int>);
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                                  ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                                  ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+23]]:31
// CHECK:STDERR:        │   interface Inner {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ 'Inner' has been explicitly marked deleted here
// CHECK:STDERR:        ·                      │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::Inner<int>);
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: attempt to use a deleted function:
// CHECK:STDERR:        ·                                  ┃        Carbon declares this name for
// CHECK:STDERR:        ·                                  ┃        something that is not supported in C++
// CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+9]]:40
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::Inner<int>);
// CHECK:STDERR:        ·                                     ━━╸╻
// CHECK:STDERR:        ·                                        ┗━━┫ error: expected '(' for
// CHECK:STDERR:        ·                                           ┃        function-style cast or type
// CHECK:STDERR:        ·                                           ┃        construction
// CHECK:STDERR:        ·                                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::Outer::Inner<int>);
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+38]]:31
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::InnerInClass<int>);
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                                  ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                                  ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE-9]]:41
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::Inner<int>);
// CHECK:STDERR:        ·                                         ┳
// CHECK:STDERR:        ·                                         ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+23]]:31
// CHECK:STDERR:        │   alias InnerInClass = Inner;
// CHECK:STDERR:        ·         ┬
// CHECK:STDERR:        ·         ╰──┤ 'InnerInClass' has been explicitly marked deleted here
// CHECK:STDERR:        ·            │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::InnerInClass<int>);
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: attempt to use a deleted function:
// CHECK:STDERR:        ·                                  ┃        Carbon declares this name for
// CHECK:STDERR:        ·                                  ┃        something that is not supported in C++
// CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+9]]:47
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::InnerInClass<int>);
// CHECK:STDERR:        ·                                            ━━╸╻
// CHECK:STDERR:        ·                                               ┗━━┫ error: expected '(' for
// CHECK:STDERR:        ·                                                  ┃        function-style cast or
// CHECK:STDERR:        ·                                                  ┃        type construction
// CHECK:STDERR:        ·                                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::Outer::InnerInClass<int>);
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+44]]:24
// CHECK:STDERR: ->     │ static_assert(!Carbon::InnerAlias<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                           ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                           ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE-9]]:48
// CHECK:STDERR: ->     │ static_assert(!Carbon::Outer::InnerInClass<int>);
// CHECK:STDERR:        ·                                                ┳
// CHECK:STDERR:        ·                                                ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                                   ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+29]]:24
// CHECK:STDERR:        │ alias InnerAlias = Outer.Inner;
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ 'InnerAlias' has been explicitly marked deleted here
// CHECK:STDERR:        ·          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(!Carbon::InnerAlias<int>);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                           ┃        declares this name for something that is not
// CHECK:STDERR:        ·                           ┃        supported in C++
// CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+15]]:38
// CHECK:STDERR: ->     │ static_assert(!Carbon::InnerAlias<int>);
// CHECK:STDERR:        ·                                   ━━╸╻
// CHECK:STDERR:        ·                                      ┗━━┫ error: expected '(' for function-style
// CHECK:STDERR:        ·                                         ┃        cast or type construction
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_interface_in_class.carbon:[[@LINE+7]]:39
// CHECK:STDERR: ->     │ static_assert(!Carbon::InnerAlias<int>);
// CHECK:STDERR:        ·                                       ┳
// CHECK:STDERR:        ·                                       ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(!Carbon::InnerAlias<int>);
''';

// --- fail_unsatisfied.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class NoImpl {
  var v: i32;
}

inline Cpp '''
template <Carbon::HasGet T> int Need() { return 1; }
// CHECK:STDERR:        ╭─┤ fail_unsatisfied.carbon:[[@LINE+23]]:31
// CHECK:STDERR:        │ interface HasGet {
// CHECK:STDERR:        ·                  ┬
// CHECK:STDERR:        ·                  ╰──┤ because '__carbon_concept_HasGet<Carbon::Main::NoImpl>()'
// CHECK:STDERR:        ·                     │ evaluated to false
// CHECK:STDERR:        ·                     │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ template <Carbon::HasGet T> int Need() { return 1; }
// CHECK:STDERR:        ·           ┬                     ┬
// CHECK:STDERR:        ·           ╰────────────────────────┤ because 'Carbon::Main::NoImpl' does not
// CHECK:STDERR:        ·                                 │  │ satisfy 'HasGet'
// CHECK:STDERR:        ·                                 │  │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                 ╰────┤ candidate template ignored: constraints
// CHECK:STDERR:        ·                                      │ not satisfied [with T = Carbon::NoImpl]
// CHECK:STDERR:        ·                                      │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int UseNeed() { return Need<Carbon::NoImpl>(); }
// CHECK:STDERR:        ·                               ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                               ┗━━┫ error: no matching function for call to
// CHECK:STDERR:        ·                                  ┃        'Need'
// CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int UseNeed() { return Need<Carbon::NoImpl>(); }
''';

// --- fail_todo_call_method.carbon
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

inline Cpp '''
template <typename T> requires Carbon::HasGet<T>
// CHECK:STDERR:        ╭─┤ fail_todo_call_method.carbon:[[@LINE+12]]:28
// CHECK:STDERR: ->     │ int UseGet(T t) { return t.Get(); }
// CHECK:STDERR:        ·     ┬                    ━ ┳
// CHECK:STDERR:        ·     │                      ┗━━┫ error: no member named 'Get' in
// CHECK:STDERR:        ·     │                         ┃        'Carbon::Main::Val'
// CHECK:STDERR:        ·     │                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ·     ╰───────────────────────────┤ in instantiation of function template
// CHECK:STDERR:        ·                                 │ specialization 'UseGet<Carbon::Main::Val>'
// CHECK:STDERR:        ·                                 │ requested here
// CHECK:STDERR:        ·                                 │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int UseGet(T t) { return t.Get(); }
''';

fn Run() -> i32 {
  var x: Val = {.v = 5};
  return Cpp.UseGet(x);
}

// --- fail_todo_generic_interface.carbon
library "[[@TEST_NAME]]";

import Cpp;

// A generic interface, and a facet type that names a specific of one, are not
// concepts yet.
interface Holds(T: type) {
  fn Get(self: Self) -> T;
}
alias HoldsInt = Holds(i32);

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE+14]]:23
// CHECK:STDERR:        │ interface Holds(T: type) {
// CHECK:STDERR:        ·                          ┬
// CHECK:STDERR:        ·                          ╰──┤ 'Holds' has been explicitly marked deleted here
// CHECK:STDERR:        ·                             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(Carbon::Holds<int, int>);
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                          ┃        declares this name for something that is not
// CHECK:STDERR:        ·                          ┃        supported in C++
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(Carbon::Holds<int, int>);
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE+45]]:23
// CHECK:STDERR: ->     │ static_assert(Carbon::HoldsInt<int>);
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                          ┃        `interop with unsupported type`
// CHECK:STDERR:        ·                          ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE-9]]:32
// CHECK:STDERR: ->     │ static_assert(Carbon::Holds<int, int>);
// CHECK:STDERR:        ·                             ━━╸╻
// CHECK:STDERR:        ·                                ┗━━┫ error: expected '(' for function-style cast
// CHECK:STDERR:        ·                                   ┃        or type construction
// CHECK:STDERR:        ·                                   ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE+29]]:23
// CHECK:STDERR:        │ alias HoldsInt = Holds(i32);
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ 'HoldsInt' has been explicitly marked deleted here
// CHECK:STDERR:        ·          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ static_assert(Carbon::HoldsInt<int>);
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: attempt to use a deleted function: Carbon
// CHECK:STDERR:        ·                          ┃        declares this name for something that is not
// CHECK:STDERR:        ·                          ┃        supported in C++
// CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE+15]]:35
// CHECK:STDERR: ->     │ static_assert(Carbon::HoldsInt<int>);
// CHECK:STDERR:        ·                                ━━╸╻
// CHECK:STDERR:        ·                                   ┗━━┫ error: expected '(' for function-style
// CHECK:STDERR:        ·                                      ┃        cast or type construction
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_generic_interface.carbon:[[@LINE+7]]:36
// CHECK:STDERR: ->     │ static_assert(Carbon::HoldsInt<int>);
// CHECK:STDERR:        ·                                    ┳
// CHECK:STDERR:        ·                                    ┗━━┫ error: expected expression
// CHECK:STDERR:        ·                                       ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static_assert(Carbon::HoldsInt<int>);
''';
