// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/movable.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/movable.carbon

// --- types.h

struct Plain { int n; signed char m; };
struct ConstField { const int n; };

struct SelfPointer {
  SelfPointer();
  SelfPointer(const SelfPointer& other);
  ~SelfPointer();
  void* self;
};
struct [[clang::trivial_abi]] TrivialAbi {
  TrivialAbi();
  TrivialAbi(const TrivialAbi& other);
  ~TrivialAbi();
  void* self;
};
struct MoveDeleted {
  int n;
  MoveDeleted(const MoveDeleted&) = default;
  MoveDeleted(MoveDeleted&&) = delete;
};
struct CopyDeleted {
  int n;
  CopyDeleted(const CopyDeleted&) = delete;
  CopyDeleted(CopyDeleted&&) = default;
};
struct OnlyAssignable {
  OnlyAssignable(const OnlyAssignable&) = delete;
  OnlyAssignable& operator=(const OnlyAssignable&) = default;
};
struct Dynamic { virtual void F(); };
struct VirtualBase : virtual Plain {};
struct DerivedOfPlain : Plain { int k; };
struct HoldsSelfPointer { SelfPointer p; };
struct NoDestructor { ~NoDestructor() = delete; };
template <typename T> struct Template { T t; };
using TemplateOfInt = Template<int>;
using TemplateOfSelfPointer = Template<SelfPointer>;
enum class Enum { A };
union Union { int a; float b; };

// --- can_move.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";

class Box(T: Core.Destroy) { var v: T; }
class Derived { extend base: Cpp.Plain; }

fn F() {
  Cpp.Plain as Core.Movable;
  Cpp.ConstField as Core.Movable;
  Cpp.DerivedOfPlain as Core.Movable;
  Cpp.MoveDeleted as Core.Movable;
  Cpp.CopyDeleted as Core.Movable;
  Cpp.TemplateOfInt as Core.Movable;
  Cpp.Enum as Core.Movable;
  Cpp.Union as Core.Movable;
  Cpp.SelfPointer* as Core.Movable;
  Box(Cpp.Plain) as Core.Movable;
  Core.MaybeUnformed(Cpp.Plain) as Core.Movable;
  Derived as Core.Movable;
  // A constructor moves the C++ part of another object.
  Box(Cpp.SelfPointer) as Core.Movable;
  (Cpp.SelfPointer, i32) as Core.Movable;
}

// --- generic.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn Require[T: Core.Movable](unused p: T*) {}

// The proof doesn't need a constraint if no part depends on the parameter.
class Holder(T: type) { var s: Cpp.SelfPointer; }
fn OfHolder[T: type](p: Holder(T)*) {
  Require(p);
}

// A constructor also moves a C++ base that has no virtual table pointer.
base class OfBase(T: type) { extend base: Cpp.SelfPointer; }
fn OfOfBase[T: type](p: OfBase(T)*) {
  Require(p);
}

// --- fail_generic_cannot_move.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";

fn Require[T: Core.Movable](unused p: T*) {}

class OfBase(T: type) { extend base: Cpp.Dynamic; }
class OfTrivialAbi(T: type) { var s: Cpp.TrivialAbi; }
class OfAssignable(T: type) { var s: Cpp.OnlyAssignable; }
fn F[T: type](p: OfBase(T)*, q: OfTrivialAbi(T)*, r: OfAssignable(T)*) {
  // CHECK:STDERR:        ╭─┤ fail_generic_cannot_move.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Require(p);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `OfBase(T)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(p);

  // CHECK:STDERR:        ╭─┤ fail_generic_cannot_move.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Require(q);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `OfTrivialAbi(T)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(q);

  // CHECK:STDERR:        ╭─┤ fail_generic_cannot_move.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Require(r);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `OfAssignable(T)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(r);
}

// --- fail_cannot_move.carbon
library "[[@TEST_NAME]]";

import Cpp library "types.h";

class Box(T: Core.Destroy) { var v: T; }
class Adapter { adapt Cpp.TrivialAbi; }
class Derived { extend base: Cpp.Dynamic; }

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.SelfPointer as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.SelfPointer` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.SelfPointer as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.TrivialAbi as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.TrivialAbi` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.TrivialAbi as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.OnlyAssignable as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.OnlyAssignable` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.OnlyAssignable as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.Dynamic as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.Dynamic` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Dynamic as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.VirtualBase as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.VirtualBase` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.VirtualBase as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.HoldsSelfPointer as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.HoldsSelfPointer` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.HoldsSelfPointer as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+22]]:20
  // CHECK:STDERR: ->     │   Cpp.NoDestructor as Core.Movable;
  // CHECK:STDERR:        ·                    ┳
  // CHECK:STDERR:        ·                    ┗━━┫ error: attempt to use a deleted function
  // CHECK:STDERR:        ·                       ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./types.h
  // CHECK:STDERR:        │ struct NoDestructor { ~NoDestructor() = delete; };
  // CHECK:STDERR:        ·                       ┬
  // CHECK:STDERR:        ·                       ╰──┤ '~NoDestructor' has been explicitly marked deleted
  // CHECK:STDERR:        ·                          │ here
  // CHECK:STDERR:        ·                          │ [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.NoDestructor as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Cpp.NoDestructor` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.NoDestructor as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Cpp.TemplateOfSelfPointer as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `TemplateOfSelfPointer` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.TemplateOfSelfPointer as Core.Movable;

  // A `choice` could hold this, and moves only bytes.
  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Box(Cpp.TrivialAbi) as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Box(Cpp.TrivialAbi as Core.Destroy)` into
  // CHECK:STDERR:        ·      ┃        type implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Box(Cpp.TrivialAbi) as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Adapter as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Adapter` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Adapter as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Derived as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Derived` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Derived as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_cannot_move.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   Core.MaybeUnformed(Cpp.SelfPointer) as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type
  // CHECK:STDERR:        ·      ┃        `Core.MaybeUnformed(Cpp.SelfPointer as Core.Destroy)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Core.MaybeUnformed(Cpp.SelfPointer) as Core.Movable;
}
