// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20 --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/incomplete_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/incomplete_class.carbon

// --- uninstantiated_specialization.carbon
library "[[@TEST_NAME]]";

// Nothing instantiates these specializations before the interfaces are
// required, so the witnesses complete them first.
import Cpp inline '''c++
template <typename T>
class D {
 public:
  D();
};
using DInt = D<int>;

template <typename T>
class Ptr {
 public:
  auto operator*() const -> T&;
};
using PtrInt = Ptr<int>;

template <typename T>
class S {
 public:
  ~S();
};
using SInt = S<int>;
''';

fn NeedDefault(generic _: Core.Default) {}
fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
fn NeedDestroy(generic _: Core.Destroy) {}

fn F() {
  NeedDefault(Cpp.DInt);
  NeedDeref(Cpp.PtrInt);
  NeedSubobjectDestroy(Cpp.SInt);
  NeedDestroy(Cpp.SInt);
}

// --- fail_forward_declared.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
class Fwd;
''';

fn NeedDefault(generic _: Core.Default) {}
fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
fn NeedDestroy(generic _: Core.Destroy) {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_forward_declared.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NeedDefault(generic _: Core.Default) {}
  // CHECK:STDERR:        ·                        ────┬──────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDefault(Cpp.Fwd);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.Fwd` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Default`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDefault(Cpp.Fwd);
  // CHECK:STDERR:        ╭─┤ fail_forward_declared.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NeedDeref(generic _: Core.CppUnsafeDeref) {}
  // CHECK:STDERR:        ·                      ──────┬───────────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDeref(Cpp.Fwd);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.Fwd` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.CppUnsafeDeref`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDeref(Cpp.Fwd);
  // CHECK:STDERR:        ╭─┤ fail_forward_declared.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn NeedSubobjectDestroy(generic _: Core.SubobjectDestroy) {}
  // CHECK:STDERR:        ·                                 ┬───────────────────────
  // CHECK:STDERR:        ·                                 ╰──┤ initializing generic parameter `_` declared
  // CHECK:STDERR:        ·                                    │ here
  // CHECK:STDERR:        ·                                    │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedSubobjectDestroy(Cpp.Fwd);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.Fwd` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.SubobjectDestroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedSubobjectDestroy(Cpp.Fwd);
  // CHECK:STDERR:        ╭─┤ fail_forward_declared.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn NeedDestroy(generic _: Core.Destroy) {}
  // CHECK:STDERR:        ·                        ────┬──────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   NeedDestroy(Cpp.Fwd);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.Fwd` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  NeedDestroy(Cpp.Fwd);
}

// --- fail_ill_formed_instantiation.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
template <typename T>
class Bad {
  // CHECK:STDERR:        ╭─┤ fail_ill_formed_instantiation.carbon:[[@LINE+23]]:17
  // CHECK:STDERR:        │ class Bad {
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ in instantiation of template class 'Bad<int>' requested here
  // CHECK:STDERR:        ·          │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   static_assert(sizeof(T) == 0);
  // CHECK:STDERR:        ·                 ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: static assertion failed due to requirement
  // CHECK:STDERR:        ·                 │  ┃        'sizeof(int) == 0'
  // CHECK:STDERR:        ·                 │  ┃        [CppInteropParseError]
  // CHECK:STDERR:        ·                 ╰────┤ expression evaluates to '4 == 0' [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn NeedDefault(generic _: Core.Default) {}
  // CHECK:STDERR:        ·                        ────┬──────────
  // CHECK:STDERR:        ·                            ╰──┤ initializing generic parameter `_` declared here
  // CHECK:STDERR:        ·                               │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   NeedDefault(Cpp.BadInt);
  // CHECK:STDERR:        ·   ───────────┬───────────
  // CHECK:STDERR:        ·              ╰──┤ in completion of type `Cpp.Bad` here [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  static_assert(sizeof(T) == 0);

 public:
  Bad();
};
using BadInt = Bad<int>;
''';

fn NeedDefault(generic _: Core.Default) {}

fn F() {
  NeedDefault(Cpp.BadInt);
}
