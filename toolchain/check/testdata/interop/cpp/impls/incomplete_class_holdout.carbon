// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20 --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/incomplete_class_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/incomplete_class_holdout.carbon

// --- fail_undefined_specialization.carbon
library "[[@TEST_NAME]]";

// `U<int>` names a template with no definition. `V<int>` names an explicit
// specialization that is declared but not defined, although the primary
// template declares every member that these interfaces look up.
import Cpp inline '''c++
template <typename T>
class U;
using UInt = U<int>;

template <typename T>
class V {
 public:
  V();
  ~V();
  auto operator*() const -> T&;
};
template <>
class V<int>;
using VInt = V<int>;
''';

fn NeedDefault(generic _: Core.Default) {}
fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_undefined_specialization.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn NeedDefault(generic _: Core.Default) {}
  // CHECK:STDERR:        ·                        ────┬──────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDefault(Cpp.UInt);
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `UInt` into type implementing `Core.Default`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDefault(Cpp.UInt);
  // CHECK:STDERR:        ╭─┤ fail_undefined_specialization.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
  // CHECK:STDERR:        ·                      ──────┬───────────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDeref(Cpp.UInt);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `UInt` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.CppUnsafeDeref`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDeref(Cpp.UInt);
  // CHECK:STDERR:        ╭─┤ fail_undefined_specialization.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
  // CHECK:STDERR:        ·                                 ┬───────────────────────
  // CHECK:STDERR:        ·                                 ╰──┤ initializing generic parameter `_` declared
  // CHECK:STDERR:        ·                                    │ here
  // CHECK:STDERR:        ·                                    │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedSubobjectDestroy(Cpp.UInt);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `UInt` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.SubobjectDestroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedSubobjectDestroy(Cpp.UInt);
  // CHECK:STDERR:        ╭─┤ fail_undefined_specialization.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn NeedDefault(generic _: Core.Default) {}
  // CHECK:STDERR:        ·                        ────┬──────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDefault(Cpp.VInt);
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `VInt` into type implementing `Core.Default`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDefault(Cpp.VInt);
  // CHECK:STDERR:        ╭─┤ fail_undefined_specialization.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
  // CHECK:STDERR:        ·                      ──────┬───────────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDeref(Cpp.VInt);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `VInt` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.CppUnsafeDeref`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDeref(Cpp.VInt);
  // CHECK:STDERR:        ╭─┤ fail_undefined_specialization.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
  // CHECK:STDERR:        ·                                 ┬───────────────────────
  // CHECK:STDERR:        ·                                 ╰──┤ initializing generic parameter `_` declared
  // CHECK:STDERR:        ·                                    │ here
  // CHECK:STDERR:        ·                                    │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedSubobjectDestroy(Cpp.VInt);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `VInt` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.SubobjectDestroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedSubobjectDestroy(Cpp.VInt);
}

// --- fail_invalid_instantiation.carbon
library "[[@TEST_NAME]]";

// Instantiating `Inv<int>` makes a member declaration invalid, so Clang marks
// the specialization invalid. It still declares every member these interfaces
// look up.
import Cpp inline '''c++
template <typename T>
class Inv {
  // CHECK:STDERR:        ╭─┤ fail_invalid_instantiation.carbon:[[@LINE+22]]:12
  // CHECK:STDERR:        │ class Inv {
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ in instantiation of template class 'Inv<int>' requested here
  // CHECK:STDERR:        ·          │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   typename T::type member;
  // CHECK:STDERR:        ·            ┳
  // CHECK:STDERR:        ·            ┗━━┫ error: type 'int' cannot be used prior to '::' because it has no
  // CHECK:STDERR:        ·               ┃        members
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn NeedDefault(generic _: Core.Default) {}
  // CHECK:STDERR:        ·                        ────┬──────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   NeedDefault(Cpp.InvInt);
  // CHECK:STDERR:        ·   ───────────┬───────────
  // CHECK:STDERR:        ·              ╰──┤ in completion of type `Cpp.Inv` here [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  typename T::type member;
 public:
  Inv();
  ~Inv();
  auto operator*() const -> int&;
};
using InvInt = Inv<int>;
''';

fn NeedDefault(generic _: Core.Default) {}
fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}

fn F() {
  NeedDefault(Cpp.InvInt);
  NeedDeref(Cpp.InvInt);
  NeedSubobjectDestroy(Cpp.InvInt);
}

// --- outer.h

template <typename T>
class Inner {
 public:
  ~Inner();
};

template <typename T>
class Outer {
 public:
  Inner<T> inner;
};

using OuterInt = Outer<int>;
using OuterChar = Outer<char>;

// --- generic.carbon
library "[[@TEST_NAME]]";

fn G(generic T: Core.Default & Core.Destroy) {
  var unused x: T;
}

// --- nested_specialization.carbon
library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "outer.h";

fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}

// Nothing instantiates `Outer<int>`, `Outer<char>`, `Inner<int>` or
// `Inner<char>` before these calls. Completing each `Outer` specialization
// instantiates its `Inner` member type, whose destructor is user-declared, so
// the implicit default constructor and destructor of `Outer` are non-trivial.
fn F() {
  NeedSubobjectDestroy(Cpp.OuterChar);
  G(Cpp.OuterInt);
}
