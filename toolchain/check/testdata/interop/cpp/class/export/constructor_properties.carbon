// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/constructor_properties.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/constructor_properties.carbon

// --- constructor.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Pair {
  var a: i32;
  var b: i32;
  fn Pair(a: i32) -> Self { return {.a = a, .b = 1}; }
}

class Default {
  var a: i32;
  fn Default() -> Self { return {.a = 1}; }
}

class Without {
  var a: i32;
  var b: i32;
  // This is no constructor.
  fn Make(a: i32) -> Self { return {.a = a, .b = 1}; }
}

// C++ has the same answers before and after it uses a constructor.
inline Cpp '''
#define CHECK_PROPERTIES() \
  static_assert(!__is_aggregate(Carbon::Pair)); \
  static_assert(!__is_constructible(Carbon::Pair)); \
  static_assert(__is_constructible(Carbon::Pair, int)); \
  static_assert(__is_constructible(Carbon::Pair, const Carbon::Pair&)); \
  static_assert(!__is_aggregate(Carbon::Default)); \
  static_assert(__is_constructible(Carbon::Default)); \
  static_assert(__is_aggregate(Carbon::Without)); \
  static_assert(__is_constructible(Carbon::Without))
CHECK_PROPERTIES();
void Use() {
  Carbon::Pair pair(1);
  Carbon::Pair copy = pair;
  Carbon::Pair braces{1};
  Carbon::Default with_default;
  Carbon::Without without{1, 2};
}
CHECK_PROPERTIES();
''';

// --- other_constructors.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Overloaded {
  var a: i32;
  overload fn Overloaded(unused a: bool) -> i32 { return 1; }
  overload fn Overloaded(a: i32) -> Self { return {.a = a}; }
}

class Generic(T: Core.Copy) {
  var a: T;
  fn Generic(a: T) -> Self { return {.a = a}; }
}

class Private {
  var a: i32;
  private fn Private(a: i32) -> Self { return {.a = a}; }
}

// C++ can't call these, but they are constructors.
class TupleParam {
  var a: i32;
  fn TupleParam(a: (i32, i32)) -> Self { return {.a = a.0}; }
}
class GenericParam {
  var a: i32;
  fn GenericParam[T: type](unused a: T) -> Self { return {.a = 1}; }
}

// These are no constructors.
class Method {
  var a: i32;
  fn Method(self) -> Self { return {.a = self.a}; }
}
class OtherResult {
  var a: i32;
  fn OtherResult() -> i32 { return 1; }
}

inline Cpp '''
static_assert(!__is_aggregate(Carbon::Overloaded));
static_assert(!__is_aggregate(Carbon::Generic<int>));
static_assert(!__is_aggregate(Carbon::Private));
static_assert(!__is_aggregate(Carbon::TupleParam));
static_assert(!__is_aggregate(Carbon::GenericParam));
static_assert(__is_aggregate(Carbon::Method));
static_assert(__is_aggregate(Carbon::OtherResult));
''';

// --- fail_no_default_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Pair {
  var a: i32;
  fn Pair(a: i32) -> Self { return {.a = a}; }
}
class Outer {
  var pair: Pair;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_no_default_constructor.carbon:[[@LINE+24]]:32
// CHECK:STDERR:        │ class Pair {
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ candidate constructor (the implicit copy constructor) not
// CHECK:STDERR:        ·            │  │ viable: requires 1 argument, but 0 were provided
// CHECK:STDERR:        ·            │  │ [CppInteropParseNote]
// CHECK:STDERR:        ·            ╰────┤ candidate constructor (the implicit move constructor) not
// CHECK:STDERR:        ·                 │ viable: requires 1 argument, but 0 were provided
// CHECK:STDERR:        ·                 │ [CppInteropParseNote]
// CHECK:STDERR:        │   var a: i32;
// CHECK:STDERR:        │   fn Pair(a: i32) -> Self { return {.a = a}; }
// CHECK:STDERR:        ·                           ┬
// CHECK:STDERR:        ·                           ╰──┤ candidate constructor not viable: requires 1
// CHECK:STDERR:        ·                              │ argument, but 0 were provided
// CHECK:STDERR:        ·                              │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Variable() { Carbon::Pair pair; }
// CHECK:STDERR:        ·                                ┳
// CHECK:STDERR:        ·                                ┗━━┫ error: no matching constructor for
// CHECK:STDERR:        ·                                   ┃        initialization of 'Carbon::Pair' (aka
// CHECK:STDERR:        ·                                   ┃        'Carbon::Main::Pair')
// CHECK:STDERR:        ·                                   ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Variable() { Carbon::Pair pair; }
// CHECK:STDERR:        ╭─┤ fail_no_default_constructor.carbon:[[@LINE+24]]:30
// CHECK:STDERR:        │ class Pair {
// CHECK:STDERR:        ·            ┬
// CHECK:STDERR:        ·            ╰──┤ candidate constructor (the implicit copy constructor) not
// CHECK:STDERR:        ·            │  │ viable: requires 1 argument, but 0 were provided
// CHECK:STDERR:        ·            │  │ [CppInteropParseNote]
// CHECK:STDERR:        ·            ╰────┤ candidate constructor (the implicit move constructor) not
// CHECK:STDERR:        ·                 │ viable: requires 1 argument, but 0 were provided
// CHECK:STDERR:        ·                 │ [CppInteropParseNote]
// CHECK:STDERR:        │   var a: i32;
// CHECK:STDERR:        │   fn Pair(a: i32) -> Self { return {.a = a}; }
// CHECK:STDERR:        ·                           ┬
// CHECK:STDERR:        ·                           ╰──┤ candidate constructor not viable: requires 1
// CHECK:STDERR:        ·                              │ argument, but 0 were provided
// CHECK:STDERR:        ·                              │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Braces() { Carbon::Pair pair{}; }
// CHECK:STDERR:        ·                              ┳   ━━
// CHECK:STDERR:        ·                              ┗━━┫ error: no matching constructor for
// CHECK:STDERR:        ·                                 ┃        initialization of 'Carbon::Pair' (aka
// CHECK:STDERR:        ·                                 ┃        'Carbon::Main::Pair')
// CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Braces() { Carbon::Pair pair{}; }
// CHECK:STDERR:        ╭─┤ fail_no_default_constructor.carbon:[[@LINE+15]]:31
// CHECK:STDERR:        │   var pair: Pair;
// CHECK:STDERR:        ·           ┬
// CHECK:STDERR:        ·           ╰──┤ default constructor of 'Outer' is implicitly deleted because
// CHECK:STDERR:        ·              │ field 'pair' has no default constructor
// CHECK:STDERR:        ·              │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Member() { Carbon::Outer outer; }
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: call to implicitly-deleted default
// CHECK:STDERR:        ·                                  ┃        constructor of 'Carbon::Outer' (aka
// CHECK:STDERR:        ·                                  ┃        'Carbon::Main::Outer')
// CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Member() { Carbon::Outer outer; }
''';

// --- outer.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Pair {
  var a: i32;
  fn Pair(a: i32) -> Self { return {.a = a}; }
}
class Outer {
  var pair: Pair;
}
base class Base {
  var a: i32;
  fn Base(a: i32) -> Self { return {.a = a}; }
}
class Derived {
  extend base: Base;
}

// Like in C++, a class with such a field or base has no default constructor
// either. It is still an aggregate.
inline Cpp '''
static_assert(__is_aggregate(Carbon::Outer));
static_assert(!__is_constructible(Carbon::Outer));
static_assert(!__is_constructible(Carbon::Derived));
void Use() { Carbon::Outer outer{Carbon::Pair(1)}; }
''';

// --- library.carbon

library "[[@TEST_NAME]]";

class Pair {
  var a: i32;
  fn Pair(a: i32) -> Self { return {.a = a}; }
}
class Generic(T: Core.Copy) {
  var a: T;
  fn Generic(a: T) -> Self { return {.a = a}; }
}

// --- import.carbon

library "[[@TEST_NAME]]";

import library "library";
import Cpp;

inline Cpp '''
static_assert(!__is_aggregate(Carbon::Pair));
static_assert(!__is_constructible(Carbon::Pair));
static_assert(!__is_aggregate(Carbon::Generic<int>));
void Use() { Carbon::Pair pair{1}; }
''';
