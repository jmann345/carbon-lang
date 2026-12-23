// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/class_named_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/class_named_function.carbon

// A function with the name of its class is a constructor in C++. These tests
// show how it stands beside the constructors that Clang declares.

// --- classes.h

#ifndef CLASSES_H
#define CLASSES_H

// A class that is not trivial to copy.
struct Text {
  Text(int length);
  Text(const Text& other);
  Text(Text&& other) noexcept;
  auto operator=(const Text& other) -> Text&;
  ~Text();
  int length;
};

// Whether C++ can construct, copy, move and assign `T` in the ways in which it
// can do so with `Twin`.
template <typename T, typename Twin>
constexpr bool SameMembers =
    __is_constructible(T, T&) == __is_constructible(Twin, Twin&) &&
    __is_constructible(T, const T&) == __is_constructible(Twin, const Twin&) &&
    __is_constructible(T, T&&) == __is_constructible(Twin, Twin&&) &&
    __is_convertible(T&, T) == __is_convertible(Twin&, Twin) &&
    __is_assignable(T&, const T&) == __is_assignable(Twin&, const Twin&) &&
    __is_nothrow_constructible(T, T&&) ==
        __is_nothrow_constructible(Twin, Twin&&) &&
    __is_trivially_constructible(T, T&) ==
        __is_trivially_constructible(Twin, Twin&) &&
    __is_trivially_copyable(T) == __is_trivially_copyable(Twin) &&
    __is_aggregate(T) == __is_aggregate(Twin);

#endif

// --- constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";

class Point { var x: i32; var y: i32; }
class Line {
  var from: Point;
  var to: Point;
  fn Line(x: i32) -> Self;
}
class Named {
  var name: Cpp.Text;
  fn Named(length: i32 = 3) -> Self;
}

inline Cpp '''
void Construct() {
  Carbon::Line line(1);
  Carbon::Line line_copy = line;
  Carbon::Named named(1);
  Carbon::Named named_copy = named;
}
''';

// --- not_exported.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";

// C++ cannot call any of these functions. That is no error, because it does not
// construct or copy an object of these classes, or of a class that holds one.
class Later;
base class TakesTuple {
  var text: Cpp.Text;
  fn TakesTuple(x: (i32, i32)) -> Self;
}
class TakesLater {
  var text: Cpp.Text;
  fn TakesLater(x: Later) -> Self;
}
class Generic {
  var text: Cpp.Text;
  fn Generic[T: type](x: T) -> Self;
}
class Overloaded {
  var text: Cpp.Text;
  overload fn Overloaded(n: i32) -> Self;
  overload fn Overloaded(x: {.n: i32}) -> Self;
}

class Fields {
  var n: i32;
  var tuple: TakesTuple;
  var later: TakesLater;
  var generic_function: Generic;
  var overloaded: Overloaded;
}
class Derived { extend base: TakesTuple; var n: i32; }
class Holder(T: type) { var n: i32; var t: T; }
class Outer { var n: i32; var fields: Fields; var elements: array(Generic, 2); }

inline Cpp '''
int Get(const Carbon::TakesTuple& tuple, const Carbon::Fields& fields,
        const Carbon::Derived& derived,
        const Carbon::Holder<Carbon::Generic>& holder,
        const Carbon::Outer& outer) {
  return tuple.text.length + fields.n + derived.n + holder.n + outer.n;
}
''';

class Later { var n: i32; }

// --- fail_not_exported_construct.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";

class TakesTuple {
  var text: Cpp.Text;
  // CHECK:STDERR:        ╭─┤ fail_not_exported_construct.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   fn TakesTuple(x: (i32, i32)) -> Self;
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map C++ type to Carbon`
  // CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn TakesTuple(x: (i32, i32)) -> Self;
}

// Here C++ needs the constructors of the class.
inline Cpp '''
void Copy(const Carbon::TakesTuple& tuple) { Carbon::TakesTuple copy(tuple); }
''';

// --- copy_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";

// The function takes the place of the implicit copy and move constructors, also
// for a class that holds or extends the class, and whichever C++ sees first.
base class FromRef {
  var text: Cpp.Text;
  fn FromRef(ref other: Self) -> Self;
}
class FromConst {
  var n: i32;
  fn FromConst(ref other: const Self) -> Self;
}
class WithDefault {
  var n: i32;
  fn WithDefault(ref other: Self, n: i32 = 7) -> Self;
}
class Private {
  var n: i32;
  private fn Private(ref other: Self) -> Self;
}
class Generic(T: type) {
  var n: i32;
  fn Generic(ref other: Self) -> Self { return {.n = other.n}; }
}
class HoldsRef { var member: FromRef; }
class HoldsConst { var member: FromConst; }
class HoldsDefault { var member: WithDefault; }
class HoldsPrivate { var member: Private; }
class HoldsGeneric { var member: Generic(i32); }
class Extends { extend base: FromRef; }
class Outer { var elements: array(HoldsRef, 2); }

inline Cpp '''
namespace Twin {
class FromRef {
 public:
  explicit FromRef(FromRef& other);
  Text text;
};
class FromConst {
 public:
  explicit FromConst(const FromConst& other);
  int n;
};
class WithDefault {
 public:
  explicit WithDefault(WithDefault& other, int n = 7);
  int n;
};
class Private {
 public:
  int n;

 private:
  explicit Private(Private& other);
};
template <typename T>
class Generic {
 public:
  explicit Generic(Generic& other);
  int n;
};
struct HoldsRef { FromRef member; };
struct HoldsConst { FromConst member; };
struct HoldsDefault { WithDefault member; };
struct HoldsPrivate { Private member; };
struct HoldsGeneric { Generic<int> member; };
struct Extends : FromRef {};
struct Outer { HoldsRef elements[2]; };
}  // namespace Twin

static_assert(SameMembers<Carbon::Outer, Twin::Outer>);
static_assert(SameMembers<Carbon::HoldsRef, Twin::HoldsRef>);
static_assert(SameMembers<Carbon::HoldsConst, Twin::HoldsConst>);
static_assert(SameMembers<Carbon::HoldsDefault, Twin::HoldsDefault>);
static_assert(SameMembers<Carbon::HoldsPrivate, Twin::HoldsPrivate>);
static_assert(SameMembers<Carbon::HoldsGeneric, Twin::HoldsGeneric>);
static_assert(SameMembers<Carbon::Extends, Twin::Extends>);
static_assert(SameMembers<Carbon::FromRef, Twin::FromRef>);
static_assert(SameMembers<Carbon::FromConst, Twin::FromConst>);
static_assert(SameMembers<Carbon::WithDefault, Twin::WithDefault>);
static_assert(SameMembers<Carbon::Private, Twin::Private>);
static_assert(SameMembers<Carbon::Generic<int>, Twin::Generic<int>>);

void Copy(Carbon::Outer& outer, Carbon::Extends& extends,
          Carbon::FromRef& from_ref, const Carbon::HoldsConst& holds_const) {
  Carbon::Outer outer_copy = outer;
  Carbon::Extends extends_copy = extends;
  Carbon::FromRef from_ref_copy(from_ref);
  Carbon::HoldsConst holds_const_copy = holds_const;
}
// Unlike in C++, there still is a default constructor.
Carbon::FromConst Default() { return Carbon::FromConst(); }
''';

// --- fail_copy_constructor_not_exported.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";

// The class says how to copy an object, but C++ cannot call the function. So
// C++ cannot copy the object in another way either.
class C {
  var n: i32;
  fn C(ref other: Self, x: (i32, i32) = (1, 2)) -> Self;
}
class D { var c: C; }

inline Cpp '''
int Get(const Carbon::D& d) { return d.c.n; }
// CHECK:STDERR:        ╭─┤ fail_copy_constructor_not_exported.carbon:[[@LINE+22]]:37
// CHECK:STDERR:        │   fn C(ref other: Self, x: (i32, i32) = (1, 2)) -> Self;
// CHECK:STDERR:        ·                                                        ┬
// CHECK:STDERR:        ·                                                        ╰──┤ 'C' has been
// CHECK:STDERR:        ·                                                           │ explicitly marked
// CHECK:STDERR:        ·                                                           │ deleted here
// CHECK:STDERR:        ·                                                           │ [CppInteropParseNote]
// CHECK:STDERR:        │ }
// CHECK:STDERR:        │ class D { var c: C; }
// CHECK:STDERR:        ·                ┬
// CHECK:STDERR:        ·                ╰──┤ copy constructor of 'D' is implicitly deleted because field
// CHECK:STDERR:        ·                   │ 'c' has a deleted copy constructor
// CHECK:STDERR:        ·                   │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Copy(Carbon::D& d) { Carbon::D copy(d); }
// CHECK:STDERR:        ·                                     ┳    ━
// CHECK:STDERR:        ·                                     ┗━━┫ error: call to implicitly-deleted copy
// CHECK:STDERR:        ·                                        ┃        constructor of 'Carbon::D' (aka
// CHECK:STDERR:        ·                                        ┃        'Carbon::Main::D')
// CHECK:STDERR:        ·                                        ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Copy(Carbon::D& d) { Carbon::D copy(d); }
''';

// --- uses_outer_class.carbon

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

// --- library.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";

class Copied {
  var n: i32;
  fn Copied(ref other: const Self) -> Self;
}
class Line {
  var from: Copied;
  var to: Copied;
  fn Line(x: (i32, i32)) -> Self;
}

// --- use_library.carbon

library "[[@TEST_NAME]]";

import library "library";
import Cpp library "classes.h";

class Holder { var n: i32; var line: Line; }

inline Cpp '''
static_assert(!__is_trivially_copyable(Carbon::Copied));
static_assert(__is_constructible(Carbon::Copied, const Carbon::Copied&));
int Get(const Carbon::Holder& holder) { return holder.n; }
''';
