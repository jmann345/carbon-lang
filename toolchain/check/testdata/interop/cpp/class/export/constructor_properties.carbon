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

class Deduced {
  var a: i32;
  fn Deduced(a: i32) -> auto { return {.a = a} as Self; }
}
class SameArguments(T: type, U: type) {
  var a: i32;
  fn SameArguments() -> package.SameArguments(T, T) { return {.a = 1}; }
}
class OneArgument(T: type) {
  var a: i32;
  fn OneArgument() -> package.OneArgument(i32) { return {.a = 1}; }
}

// These are no constructors.
class DeducedOther(T: Core.Copy) {
  var a: T;
  fn DeducedOther(a: T) -> auto { return a; }
}
class Reference {
  var a: i32;
  fn Reference(ref a: Self) -> ref Self { return a; }
}
class GenericReference {
  var a: i32;
  fn GenericReference[T: type](ref a: Self, unused b: T) -> ref Self {
    return a;
  }
}
class Alias {
  var a: i32;
  fn Make(a: i32) -> Self { return {.a = a}; }
  alias Alias = Make;
}
class AliasOfOverloads {
  var a: i32;
  overload fn Make(a: i32) -> Self { return {.a = a}; }
  overload fn Make(unused a: bool) -> Self { return {.a = 1}; }
  alias AliasOfOverloads = Make;
}
class AliasOfType {
  var a: i32;
  alias AliasOfType = i32;
}
// The result can only be deduced with a complete class, so C++ doesn't know this
// constructor before it looks for one.
class DeducedInGeneric(T: Core.Copy) {
  var a: T;
  fn DeducedInGeneric(a: T) -> auto { return {.a = a} as Self; }
}
class CopyOfOther(T: Core.Copy) {
  var a: i32;
  fn CopyOfOther(ref other: package.CopyOfOther(i32)) -> Self {
    return {.a = other.a};
  }
}
class TwoParameters {
  var a: i32;
  fn TwoParameters(ref other: Self, b: i32) -> Self {
    return {.a = other.a + b};
  }
}
class TupleAfter {
  var a: i32;
  fn TupleAfter(ref other: Self, (b: i32, c: i32)) -> Self {
    return {.a = other.a + b + c};
  }
}
class TupleAround {
  var a: i32;
  fn TupleAround((ref other: Self, b: i32)) -> Self {
    return {.a = other.a + b};
  }
}
class CopyBesideEmptyTuple {
  var a: i32;
  fn CopyBesideEmptyTuple((), ref other: Self, ()) -> Self {
    return {.a = other.a};
  }
}
class CopyWithDefaultTuple {
  var a: i32;
  fn CopyWithDefaultTuple(ref other: Self, (b: i32, c: i32) = (1, 2)) -> Self {
    return {.a = other.a + b + c};
  }
}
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
static_assert(!__is_aggregate(Carbon::Deduced));
static_assert(!__is_aggregate(Carbon::SameArguments<int, int>));
static_assert(__is_aggregate(Carbon::SameArguments<int, bool>));
static_assert(!__is_aggregate(Carbon::OneArgument<int>));
static_assert(__is_aggregate(Carbon::OneArgument<bool>));
static_assert(__is_aggregate(Carbon::DeducedOther<int>));
static_assert(sizeof(Carbon::DeducedOther<int>) == 4);
static_assert(__is_aggregate(Carbon::Reference));
static_assert(__is_aggregate(Carbon::GenericReference));
static_assert(__is_aggregate(Carbon::Alias));
static_assert(__is_aggregate(Carbon::AliasOfOverloads));
static_assert(__is_aggregate(Carbon::AliasOfType));
static_assert(!__is_constructible(Carbon::CopyOfOther<int>, const Carbon::CopyOfOther<int>&));
static_assert(__is_constructible(Carbon::CopyOfOther<bool>, const Carbon::CopyOfOther<bool>&));
static_assert(__is_constructible(Carbon::CopyOfOther<bool>, Carbon::CopyOfOther<int>&));
static_assert(!__is_aggregate(Carbon::TwoParameters));
static_assert(!__is_aggregate(Carbon::TupleAfter));
static_assert(__is_constructible(Carbon::TupleAfter, const Carbon::TupleAfter&));
static_assert(!__is_aggregate(Carbon::TupleAround));
static_assert(__is_constructible(Carbon::TupleAround, const Carbon::TupleAround&));
static_assert(!__is_constructible(Carbon::CopyBesideEmptyTuple, const Carbon::CopyBesideEmptyTuple&));
static_assert(__is_constructible(Carbon::CopyBesideEmptyTuple, Carbon::CopyBesideEmptyTuple&));
static_assert(!__is_constructible(Carbon::CopyWithDefaultTuple, const Carbon::CopyWithDefaultTuple&));
// C++ doesn't get the default value of a tuple pattern.
static_assert(!__is_constructible(Carbon::CopyWithDefaultTuple, Carbon::CopyWithDefaultTuple&));
static_assert(__is_constructible(Carbon::TwoParameters, const Carbon::TwoParameters&));
static_assert(__is_aggregate(Carbon::Method));
static_assert(__is_aggregate(Carbon::OtherResult));
void Use() {
  Carbon::Deduced deduced{1};
  Carbon::DeducedInGeneric<int> deduced_in_generic(1);
  Carbon::SameArguments<int, int> same;
  Carbon::OneArgument<int> one;
  Carbon::GenericReference reference{1};
  Carbon::Alias alias{1};
  Carbon::Alias no_value;
  Carbon::Alias copy = alias;
  Carbon::AliasOfOverloads overloads{1};
  Carbon::AliasOfOverloads no_value_either;
  Carbon::AliasOfType type;
}
''';

// --- fail_copy_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Copied {
  var a: i32;
  fn Copied(ref other: Self) -> Self { return {.a = other.a}; }
}
class Generic(T: Core.Copy) {
  var a: T;
  fn Generic(ref other: Self, unused b: i32 = 1) -> Self { return {.a = other.a}; }
}

interface HasValue { let Value: i32; }
class One {}
impl One as HasValue where .Value = 1 {}
// C++ doesn't get this default value.
class DependentValue(T: HasValue) {
  var a: i32;
  fn DependentValue(ref other: Self, b: i32 = T.Value) -> Self {
    return {.a = other.a + b};
  }
}
fn Make() -> DependentValue(One) { return {.a = 1}; }

// As in C++, there is no other copy constructor beside the one of the class. It
// is `explicit`.
inline Cpp '''
void Take(Carbon::Copied copied);
// CHECK:STDERR:        ╭─┤ fail_copy_constructor.carbon:[[@LINE+15]]:58
// CHECK:STDERR:        │   fn Copied(ref other: Self) -> Self { return {.a = other.a}; }
// CHECK:STDERR:        ·                                      ┬
// CHECK:STDERR:        ·                                      ╰──┤ explicit constructor is not a
// CHECK:STDERR:        ·                                         │ candidate
// CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Initialize(Carbon::Copied& copied) { Carbon::Copied copy = copied; }
// CHECK:STDERR:        ·                                                          ┳      ━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: no matching constructor for initialization of 'Carbon::Copied' (aka
// CHECK:STDERR:        · ┃        'Carbon::Main::Copied')
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Initialize(Carbon::Copied& copied) { Carbon::Copied copy = copied; }
// CHECK:STDERR:        ╭─┤ fail_copy_constructor.carbon:[[@LINE+17]]:59
// CHECK:STDERR:        │   fn Copied(ref other: Self) -> Self { return {.a = other.a}; }
// CHECK:STDERR:        ·                                      ┬
// CHECK:STDERR:        ·                                      ╰──┤ candidate constructor not viable: 1st
// CHECK:STDERR:        ·                                         │ argument ('const Carbon::Copied' (aka
// CHECK:STDERR:        ·                                         │ 'const Carbon::Main::Copied')) would
// CHECK:STDERR:        ·                                         │ lose const qualifier
// CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Const(const Carbon::Copied& copied) { Carbon::Copied copy(copied); }
// CHECK:STDERR:        ·                                                           ┳    ━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: no matching constructor for initialization of 'Carbon::Copied' (aka
// CHECK:STDERR:        · ┃        'Carbon::Main::Copied')
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Const(const Carbon::Copied& copied) { Carbon::Copied copy(copied); }
// CHECK:STDERR:        ╭─┤ fail_copy_constructor.carbon:[[@LINE+14]]:35
// CHECK:STDERR:        │   fn Copied(ref other: Self) -> Self { return {.a = other.a}; }
// CHECK:STDERR:        ·                                      ┬
// CHECK:STDERR:        ·                                      ╰──┤ candidate constructor not viable:
// CHECK:STDERR:        ·                                         │ expects an lvalue for 1st argument
// CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ ... { Carbon::Copied copy(static_cast<Carbon::Copied&&>(*(Carbon::Copied*)0))...
// CHECK:STDERR:        ·                      ┳    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: no matching constructor for initialization of
// CHECK:STDERR:        ·                         ┃        'Carbon::Copied' (aka 'Carbon::Main::Copied')
// CHECK:STDERR:        ·                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Temporary() { Carbon::Copied copy(static_cast<Carbon::Copied&&>(*(Carbon::Copied*)0)); }
// CHECK:STDERR:        ╭─┤ fail_copy_constructor.carbon:[[@LINE+21]]:45
// CHECK:STDERR:        │   fn Copied(ref other: Self) -> Self { return {.a = other.a}; }
// CHECK:STDERR:        ·                                      ┬
// CHECK:STDERR:        ·                                      ╰──┤ explicit constructor is not a
// CHECK:STDERR:        ·                                         │ candidate
// CHECK:STDERR:        ·                                         │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ void Take(Carbon::Copied copied);
// CHECK:STDERR:        ·                          ┬
// CHECK:STDERR:        ·                          ╰──┤ passing argument to parameter 'copied' here
// CHECK:STDERR:        ·                             │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void ByValue(Carbon::Copied& copied) { Take(copied); }
// CHECK:STDERR:        ·                                             ┳━━━━━
// CHECK:STDERR:        ·                                             ┗━━┫ error: no matching constructor
// CHECK:STDERR:        ·                                                ┃        for initialization of
// CHECK:STDERR:        ·                                                ┃        'Carbon::Copied' (aka
// CHECK:STDERR:        ·                                                ┃        'Carbon::Main::Copied')
// CHECK:STDERR:        ·                                                ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void ByValue(Carbon::Copied& copied) { Take(copied); }
// CHECK:STDERR:        ╭─┤ fail_copy_constructor.carbon:[[@LINE+18]]:73
// CHECK:STDERR:        │ ...ric(ref other: Self, unused b: i32 = 1) -> Self { return {.a = other.a}; }
// CHECK:STDERR:        ·                                                    ┬
// CHECK:STDERR:        ·                                                    ╰──┤ candidate constructor
// CHECK:STDERR:        ·                                                       │ not viable: 1st argument
// CHECK:STDERR:        ·                                                       │ ('const
// CHECK:STDERR:        ·                                                       │ Carbon::Generic<int>')
// CHECK:STDERR:        ·                                                       │ would lose const
// CHECK:STDERR:        ·                                                       │ qualifier
// CHECK:STDERR:        ·                                                       │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ ...stGeneric(const Carbon::Generic<int>& g) { Carbon::Generic<int> copy(g); }
// CHECK:STDERR:        ·                                                                    ┳    ━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: no matching constructor for initialization of 'Carbon::Generic<int>'
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void ConstGeneric(const Carbon::Generic<int>& g) { Carbon::Generic<int> copy(g); }
void Dependent() {
  auto&& made = Carbon::Make();
  // CHECK:STDERR:        ╭─┤ fail_copy_constructor.carbon:[[@LINE+19]]:8
  // CHECK:STDERR:        │   fn DependentValue(ref other: Self, b: i32 = T.Value) -> Self {
  // CHECK:STDERR:        ·                                                                ┬
  // CHECK:STDERR:        ·                                                                ╰──┤ candidate
  // CHECK:STDERR:        ·                                                                   │ constructor
  // CHECK:STDERR:        ·                                                                   │ not viable:
  // CHECK:STDERR:        ·                                                                   │ requires 2
  // CHECK:STDERR:        ·                                                                   │ arguments,
  // CHECK:STDERR:        ·                                                                   │ but 1 was
  // CHECK:STDERR:        ·                                                                   │ provided
  // CHECK:STDERR:        ·                                                                   │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   auto copy(made);
  // CHECK:STDERR:        ·        ┳    ━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: no matching constructor for initialization of
  // CHECK:STDERR:        ·           ┃        'Carbon::Main::DependentValue<Carbon::Main::One>'
  // CHECK:STDERR:        ·           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto copy(made);
}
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
