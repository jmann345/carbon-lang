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

// --- not_exported_in_cpp_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "classes.h";
import Cpp inline '''
// A class that C++ cannot copy or move.
struct Pinned {
  Pinned(const Pinned&) = delete;
  ~Pinned();
  int n;
};
''';

// C++ cannot copy these objects. So when Clang finishes a C++ class with such an
// object, it already asks how to copy it. That exports none of these functions.
class Later;
base class TakesTuple {
  var pinned: Cpp.Pinned;
  fn TakesTuple(x: (i32, i32)) -> Self;
}
class TakesLater {
  var pinned: Cpp.Pinned;
  fn TakesLater(x: Later) -> Self;
}
class Generic {
  var pinned: Cpp.Pinned;
  fn Generic[T: type](x: T) -> Self;
}
class Holder(T: type) {
  var t: T;
  fn Holder(x: (T*, i32)) -> Self;
}
class Constructible {
  var pinned: Cpp.Pinned;
  fn Constructible(n: i32) -> Self;
}

// Here, only the other field of the C++ class is an object that C++ cannot copy.
class Copyable {
  var text: Cpp.Text;
  fn Copyable(x: (i32, i32)) -> Self;
}

inline Cpp '''
template <typename T>
struct Template {
  T object;
};
struct Member {
  Carbon::TakesTuple object;
  int n;
};
struct Derived : Carbon::TakesTuple {
  int n;
};
struct Array {
  Carbon::TakesLater objects[2];
  int n;
};
struct Defaulted {
  Carbon::Generic object;
  int n;
  Defaulted& operator=(const Defaulted&) = default;
  ~Defaulted() = default;
};
struct TwoFields {
  Carbon::Copyable object;
  Pinned pinned;
};

int Get(const Member& member, const Derived& derived, const Array& array,
        const Defaulted& defaulted, const TwoFields& two_fields,
        const Template<Carbon::TakesLater>& later,
        const Template<Carbon::Holder<Carbon::TakesTuple>>& holder) {
  return member.n + derived.n + array.n + defaulted.n + two_fields.pinned.n +
         later.object.pinned.n + holder.object.t.pinned.n;
}

// The function is still exported when C++ constructs an object.
struct HasConstructible {
  Carbon::Constructible object;
  HasConstructible() : object(1) {}
};
static_assert(!__is_constructible(HasConstructible, HasConstructible&));
static_assert(!__is_constructible(HasConstructible, HasConstructible&&));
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

// These functions are copy constructors in C++. As long as C++ does not copy an
// object of the class, or of a class that contains one, nothing is exported.
// TODO: Declare the copy constructor when the class is completed.
class NoCopy { var n: i32; }
base class FromRef {
  var text: Cpp.Text;
  fn FromRef(ref other: Self) -> Self;
}
class FromConst {
  var n: i32;
  fn FromConst(ref other: const Self) -> Self;
}
class DefaultNotExported {
  var n: i32;
  fn DefaultNotExported(ref other: Self, var x: NoCopy = {.n = 6}) -> Self;
}
class NotExported {
  var n: i32;
  fn NotExported(ref other: Self, x: (i32, i32) = (1, 2)) -> Self;
}
class Generic(T: type) {
  var n: i32;
  fn Generic(ref other: Self, x: {.n: i32} = {.n = 1}) -> Self;
}

inline Cpp '''
template <typename T> struct CppHolder { T member; };
template <typename T> struct CppDerived : T {};
''';

class Holder(T: type) { var member: T; }
class Outer {
  var elements: array(DefaultNotExported, 2);
  var not_exported: Holder(NotExported);
  var through_cpp: Cpp.CppHolder(Holder(Generic(i32)));
}
class Derived { extend base: FromRef; var n: i32; }

inline Cpp '''
int Get(const Carbon::Outer& outer, const Carbon::Derived& derived,
        const Carbon::FromConst& from_const) {
  return outer.elements[1].n + outer.not_exported.member.n +
         outer.through_cpp.member.member.n + derived.n + from_const.n;
}

void Copy(Carbon::FromRef& from_ref, const Carbon::FromConst& from_const) {
  Carbon::FromRef from_ref_copy(from_ref);
  Carbon::FromConst from_const_copy(from_const);
}
''';

// --- copy_constructor_needs_class.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template <typename T>
struct Lazy {
  template <typename U = T, int size = sizeof(U)>
  Lazy() {}
  T* value;
};
''';

// The default constructor of `Lazy` needs the complete `Node`.
class Node;
alias LazyNode = Cpp.Lazy(Node);
class Node {
  var next: LazyNode;
  var n: i32;
  fn Node(ref other: Self) -> Self;
}

inline Cpp '''
int Get(const Carbon::Node& node) { return node.n; }
''';

// --- template_asks_for_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template <bool> struct EnableIf {};
template <> struct EnableIf<true> { using Type = int; };

// To copy a `Pointer`, C++ asks for the constructors and the operators of `T`.
template <typename T>
struct Pointer {
  Pointer();
  Pointer(const Pointer& other);
  template <typename U,
            typename EnableIf<__is_constructible(T, U)>::Type = 0>
  Pointer(U&& other);
  template <typename U, typename V = T,
            typename EnableIf<(V() == V())>::Type = 0>
  Pointer(U&& other, int = 0);
  T* value;
};
''';

class Later;
class TakesTuple { var n: i32; fn TakesTuple(x: (i32, i32)) -> Self; }
class TakesLater { var n: i32; fn TakesLater(x: Later) -> Self; }

// These classes contain no object of the other classes, only a pointer.
class HoldsTuple { var n: i32; var pointer: Cpp.Pointer(TakesTuple); }
class HoldsLater { var n: i32; var pointer: Cpp.Pointer(TakesLater); }

inline Cpp '''
int Get(const Carbon::HoldsTuple& tuple, const Carbon::HoldsLater& later) {
  return tuple.n + later.n;
}
''';

class Later { var n: i32; }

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
  fn Copied(ref other: const Self, x: i32 = 1) -> Self;
}
class Line {
  var text: Cpp.Text;
  fn Line(x: (i32, i32)) -> Self;
}

// --- use_library.carbon

library "[[@TEST_NAME]]";

import library "library";
import Cpp library "classes.h";

class Holder { var copied: Copied; var line: Line; }

inline Cpp '''
int Get(const Carbon::Holder& holder) {
  return holder.copied.n + holder.line.text.length;
}
''';
