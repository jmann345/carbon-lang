// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/implicit_members.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/implicit_members.carbon

// --- members.h

#ifndef MEMBERS_H
#define MEMBERS_H

// Whether C++ can construct, copy, move, assign and destroy `T` in the ways in
// which it can do so with `Twin`.
template <typename T, typename Twin>
constexpr bool SameMembers =
    __is_constructible(T) == __is_constructible(Twin) &&
    __is_constructible(T, T&) == __is_constructible(Twin, Twin&) &&
    __is_constructible(T, const T&) == __is_constructible(Twin, const Twin&) &&
    __is_constructible(T, T&&) == __is_constructible(Twin, Twin&&) &&
    __is_assignable(T&, const T&) == __is_assignable(Twin&, const Twin&) &&
    __is_assignable(T&, T&&) == __is_assignable(Twin&, Twin&&) &&
    __is_nothrow_constructible(T, T&&) ==
        __is_nothrow_constructible(Twin, Twin&&) &&
    __is_trivially_constructible(T, const T&) ==
        __is_trivially_constructible(Twin, const Twin&) &&
    __is_destructible(T) == __is_destructible(Twin) &&
    __is_trivially_copyable(T) == __is_trivially_copyable(Twin) &&
    __is_abstract(T) == __is_abstract(Twin) &&
    __is_aggregate(T) == __is_aggregate(Twin);

// The address of an object is known to the object, so it cannot be moved by
// copying its bytes.
struct String {
  String(int length);
  String(const String& other);
  String(String&& other) noexcept;
  auto operator=(const String& other) -> String&;
  auto operator=(String&& other) noexcept -> String&;
  ~String();

  String* self;
  int length;
};

struct MoveOnly {
  MoveOnly();
  MoveOnly(MoveOnly&& other);
  auto operator=(MoveOnly&& other) -> MoveOnly&;
  int n;
};

struct Pinned {
  Pinned();
  Pinned(const Pinned& other) = delete;
  auto operator=(const Pinned& other) -> Pinned& = delete;
  ~Pinned();
  int n;
};

// `PureDestructor` is abstract only because of its destructor, and a class that
// extends it has a destructor of its own.
struct PureDestructor {
  virtual ~PureDestructor() = 0;
};
struct PureFunction {
  virtual ~PureFunction() = 0;
  virtual auto F() const -> int = 0;
};

#endif

// --- same_as_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp library "members.h";

class Scalars { var a: i32; var b: i32; }
class Nested { var a: Scalars; var b: Scalars; }
class WithString { var n: i32; var s: Cpp.String; }
class WithMoveOnly { var m: Cpp.MoveOnly; }
class WithPinned { var p: Cpp.Pinned; }
class WithPrivate { private var s: Cpp.String; }
base class Base { var s: Cpp.String; }
class Derived { extend base: Base; var n: i32; }
class CppBase { extend base: Cpp.String; var n: i32; }
class Generic(T: type) { var n: i32; var t: T; }
union Union { var a: i32; var b: Scalars; }

inline Cpp '''
namespace Twin {
struct Scalars { int a, b; };
struct Nested { Scalars a, b; };
struct WithString { int n; String s; };
struct WithMoveOnly { MoveOnly m; };
struct WithPinned { Pinned p; };
class WithPrivate { String s; };
struct Base { String s; };
struct Derived : Base { int n; };
struct CppBase : String { int n; };
template <typename T> struct Generic { int n; T t; };
union Union { int a; Scalars b; };
}  // namespace Twin

static_assert(SameMembers<Carbon::Scalars, Twin::Scalars>);
static_assert(SameMembers<Carbon::Nested, Twin::Nested>);
static_assert(SameMembers<Carbon::WithString, Twin::WithString>);
static_assert(SameMembers<Carbon::WithMoveOnly, Twin::WithMoveOnly>);
static_assert(SameMembers<Carbon::WithPinned, Twin::WithPinned>);
static_assert(SameMembers<Carbon::WithPrivate, Twin::WithPrivate>);
static_assert(SameMembers<Carbon::Base, Twin::Base>);
static_assert(SameMembers<Carbon::Derived, Twin::Derived>);
static_assert(SameMembers<Carbon::CppBase, Twin::CppBase>);
static_assert(SameMembers<Carbon::Generic<int>, Twin::Generic<int>>);
static_assert(SameMembers<Carbon::Generic<String>, Twin::Generic<String>>);
static_assert(SameMembers<Carbon::Generic<Carbon::Nested>,
                          Twin::Generic<Twin::Nested>>);
static_assert(SameMembers<Carbon::Union, Twin::Union>);
''';

// --- abstract.carbon

library "[[@TEST_NAME]]";

import Cpp library "members.h";

class ExtendsDestructor { extend base: Cpp.PureDestructor; }
class ExtendsDestructorGeneric(T: type) {
  extend base: Cpp.PureDestructor;
  var t: T;
}
base class ExtendsFunction { extend base: Cpp.PureFunction; }
base class ExtendsFunctionGeneric(T: type) {
  extend base: Cpp.PureFunction;
  var t: T;
}

inline Cpp '''
struct DestructorTwin : PureDestructor {};
struct FunctionTwin : PureFunction {};
static_assert(!__is_abstract(DestructorTwin));
static_assert(!__is_abstract(Carbon::ExtendsDestructor));
static_assert(!__is_abstract(Carbon::ExtendsDestructorGeneric<int>));
static_assert(__is_abstract(FunctionTwin));
static_assert(__is_abstract(Carbon::ExtendsFunction));
static_assert(__is_abstract(Carbon::ExtendsFunctionGeneric<int>));
''';

// --- call_result_by_value.carbon

library "[[@TEST_NAME]]";

import Cpp library "members.h";

class Point { var x: i32; var y: i32; }
class Line { var from: Point; var to: Point; }
class Named { var line: Line; var name: Cpp.String; }
class Generic(T: type) { var t: T; }

fn MakeLine() -> Line;
fn MakeNamed() -> Named;
fn MakeGeneric() -> Generic(Named);

inline Cpp '''
void TakeLine(Carbon::Line line);
void TakeNamed(Carbon::Named named);
void TakeGeneric(Carbon::Generic<Carbon::Named> named);
''';

fn Call() {
  Cpp.TakeLine(MakeLine());
  Cpp.TakeNamed(MakeNamed());
  Cpp.TakeGeneric(MakeGeneric());
}

// --- constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "members.h";

class Point { var x: i32; var y: i32; }

// The function that is a constructor in C++ is found beside the implicit
// constructors that Clang declares with the class.
class Line {
  var from: Point;
  var to: Point;
  fn Line(x: i32) -> Self;
}
class Named {
  var name: Cpp.String;
  fn Named(length: i32) -> Self;
}

// This one is a copy constructor in C++, so there is no implicit one.
class CopiesRef {
  var point: Point;
  fn CopiesRef(ref other: Self) -> Self;
}

inline Cpp '''
void Construct(Carbon::CopiesRef& ref) {
  Carbon::Line line(1);
  Carbon::Line line_copy = line;
  Carbon::Named named(1);
  Carbon::Named named_copy = named;
  Carbon::CopiesRef ref_copy(ref);
}

struct CopiesRefTwin {
  Carbon::Point point;
  explicit CopiesRefTwin(CopiesRefTwin& other);
};
static_assert(!__is_constructible(CopiesRefTwin, const CopiesRefTwin&));
static_assert(!__is_constructible(Carbon::CopiesRef, const Carbon::CopiesRef&));
''';

// --- constructor_not_exported.carbon

library "[[@TEST_NAME]]";

import Cpp library "members.h";

// C++ cannot call this function, but it does not construct a `Named`.
class Named {
  var n: i32;
  var name: Cpp.String;
  fn Named[T: type](x: T) -> Self;
}

inline Cpp '''
int Get(Carbon::Named& named) { return named.n; }
''';

// --- constructor_uses_outer_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Outer;
class Point { var x: i32; var y: i32; }

// To declare the copy constructor of `Outer`, Clang looks up the constructors
// of `Inner`. One of them takes an `Outer` by value, which must be complete.
class Inner {
  var point: Point;
  fn Inner(outer: Outer) -> Self;
}
class Outer { var inner: Inner; }

inline Cpp '''
void Construct(Carbon::Outer& outer) {
  Carbon::Outer outer_copy = outer;
  Carbon::Inner inner(outer);
}
''';

// --- operator_after_use.carbon

library "[[@TEST_NAME]]";

import Cpp;

class C { var n: i32; }
impl C as Core.EqWith(i32) {
  fn Equal(self, other: i32) -> bool;
  fn NotEqual(self, other: i32) -> bool;
}

inline Cpp '''
int Get(Carbon::C& c) { return c.n; }
''';

// C++ has the complete class already, but has not looked for the operator.
impl C as Core.EqWith(C) {
  fn Equal(self, other: C) -> bool;
  fn NotEqual(self, other: C) -> bool;
}

inline Cpp '''
bool Compare(Carbon::C& a, Carbon::C& b) { return a == b && a == 1; }
''';

// --- no_warning.carbon

library "[[@TEST_NAME]]";

import Cpp;

// Clang warns about such a class in C++ code, as it has no constructor.
class PrivateConst { private var n: const i32; }

inline Cpp '''
void Take(Carbon::PrivateConst p);
void Call(Carbon::PrivateConst& p) { Take(p); }
''';

// --- library.carbon

library "[[@TEST_NAME]]";

import Cpp library "members.h";

class Point { var x: i32; var y: i32; }
class Named {
  var point: Point;
  var name: Cpp.String;
  fn Named(length: i32) -> Self;
}
class Generic(T: type) { extend base: Cpp.PureDestructor; var t: T; }
fn MakeNamed() -> Named;

// Destroying an object imports impls from the prelude into this file, which
// don't count as impls of this file in one that imports it.
fn DestroyPoint() { var unused point: Point = {.x = 1, .y = 2}; }

// --- use_library.carbon

library "[[@TEST_NAME]]";

import library "library";
import Cpp library "members.h";

inline Cpp '''
static_assert(__is_trivially_copyable(Carbon::Point));
static_assert(!__is_trivially_copyable(Carbon::Named));
static_assert(__is_constructible(Carbon::Named, const Carbon::Named&));
static_assert(__is_constructible(Carbon::Named, int));
static_assert(!__is_abstract(Carbon::Generic<int>));

void TakeNamed(Carbon::Named named);
''';

fn Call() {
  Cpp.TakeNamed(MakeNamed());
}
