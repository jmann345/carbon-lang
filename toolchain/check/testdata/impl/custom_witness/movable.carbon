// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/unformed.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/movable.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/movable.carbon

// --- types.carbon
library "[[@TEST_NAME]]";

class Final { var x: {}; }
base class Extensible { var x: {}; }
base class Dynamic { var x: {}; virtual fn F(unused self) {} }
base class DerivedDynamic { extend base: Dynamic; }
class FinalDynamic { extend base: Dynamic; }
class HasDestructor {
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}
class Box(T: Core.Destroy) { var v: T; }
class PointerBox(T: Core.Destroy) { var p: T*; }
base class DynamicBox(T: Core.Destroy) {
  var v: T;
  virtual fn F(unused self) {}
}
class Slot(T: Core.Destroy) { var v: Core.MaybeUnformed(T); }
class Adapter(T: Core.Destroy) { adapt T; }
class AdapterOfFinal { adapt FinalDynamic; }
class AdapterOfAdapter { adapt Adapter(Dynamic); }

fn Require[T: Core.Movable](unused p: T*) {}
fn RequireDestroy[T: Core.Destroy](unused p: T*) {}

// --- concrete.carbon
library "[[@TEST_NAME]]";

import library "types";

fn F() {
  {} as Core.Movable;
  Final as Core.Movable;
  Extensible as Core.Movable;
  FinalDynamic as Core.Movable;
  HasDestructor as Core.Movable;
  AdapterOfFinal as Core.Movable;
  Dynamic* as Core.Movable;
  const Dynamic* as Core.Movable;
  partial Extensible as Core.Movable;
  // Each part is a complete object.
  (Final, Dynamic) as Core.Movable;
  {.a: Dynamic} as Core.Movable;
  Box(Dynamic) as Core.Movable;
  Box(const Final) as Core.Movable;
  Adapter(Box(Dynamic)) as Core.Movable;
  // The bytes move a value, if there is one.
  Slot(Final) as Core.Movable;
  Slot(Dynamic*) as Core.Movable;
}

// --- fail_not_movable.carbon
library "[[@TEST_NAME]]";

import library "types";

class Incomplete;

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Dynamic as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Dynamic` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Dynamic as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   DerivedDynamic as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `DerivedDynamic` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  DerivedDynamic as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   partial Dynamic as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `partial Dynamic` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  partial Dynamic as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   const Final as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `const Final` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  const Final as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Adapter(Dynamic) as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Adapter(Dynamic as Core.Destroy)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Adapter(Dynamic) as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   AdapterOfAdapter as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `AdapterOfAdapter` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AdapterOfAdapter as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   DynamicBox(Final) as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `DynamicBox(Final as Core.Destroy)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  DynamicBox(Final) as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Core.MaybeUnformed(Dynamic) as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Core.MaybeUnformed(Dynamic)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Core.MaybeUnformed(Dynamic) as Core.Movable;

  // CHECK:STDERR:        ╭─┤ fail_not_movable.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Incomplete as Core.Movable;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Incomplete` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Incomplete as Core.Movable;
}

// --- generic.carbon
library "[[@TEST_NAME]]";

import library "types";

fn Bound[T: Core.Movable](p: T*, a: (T, T*)*, b: {.a: T}*, c: Box(T)*,
                          d: Adapter(T)*, e: Adapter(Box(T))*) {
  Require(p);
  Require(a);
  Require(b);
  Require(c);
  Require(d);
  Require(e);
  RequireDestroy(p);
  RequireDestroy(c);
}

fn Pointer[T: Core.Destroy](p: PointerBox(T)*, q: Slot(T*)*) {
  Require(p);
  Require(q);
}

fn OfBox[T: Core.Destroy where Box(.Self) impls Core.Movable](
    p: Box(T)*, q: (Box(T), {})*) {
  Require(p);
  Require(q);
}

fn Variadic[... each T: Core.Movable](p: (... each T)*) {
  Require(p);
}

interface HasAssociated { let A: Core.Movable; }
fn Associated[T: HasAssociated](p: Box(T.A)*) {
  Require(p);
}

interface RequiresMovable { require impls Core.Movable; }
impl Final as RequiresMovable {}
impl forall [T: Core.Movable] Box(T) as RequiresMovable {}
fn Required[T: RequiresMovable](p: T*) {
  Require(p);
}

fn Call(p: Box(Dynamic)*, q: (Box(Dynamic), {})*, r: Final*) {
  OfBox(p, q);
  Required(r);
}

// --- fail_not_bounded.carbon
library "[[@TEST_NAME]]";

import library "types";

fn OnlyDestroy[T: Core.Destroy](p: T*, q: Box(T)*, r: (T, {})*) {
  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(p);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `T` that implements `Core.Destroy` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(p);

  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   Require(q);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Box(T)` into type implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(q);

  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(r);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `(T, {})` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(r);
}

fn OnlyTrivialDestroy[T: Core.TrivialDestroy](p: T*) {
  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(p);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `T` that implements `Core.TrivialDestroy` into
  // CHECK:STDERR:        ·      ┃        type implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(p);
}

fn Bound[T: Core.Movable](p: Slot(T)*, q: DynamicBox(T)*, r: const T*) {
  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(p);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Slot(T as Core.Destroy)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(p);

  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(q);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `DynamicBox(T as Core.Destroy)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(q);

  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(r);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `const T` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(r);
}

// The box moves its member as a complete object, which says nothing about a
// base.
fn OfBox[T: Core.Destroy where Box(.Self) impls Core.Movable](
    p: T*, q: Adapter(T)*) {
  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+15]]:3
  // CHECK:STDERR: ->     │   Require(p);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `T` that implements
  // CHECK:STDERR:        ·      ┃        `Core.Destroy where Box(.Self) impls Core.Movable` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(p);

  // CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   Require(q);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Adapter(T as Core.Destroy)` into type
  // CHECK:STDERR:        ·      ┃        implementing `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(q);
}

interface HasAssociated { let A: Core.Movable; }
// CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+9]]:40
// CHECK:STDERR: ->     │ impl Final as HasAssociated where .A = Dynamic {}
// CHECK:STDERR:        ·                                        ┳━━━━━━
// CHECK:STDERR:        ·                                        ┗━━┫ error: cannot convert type `Dynamic`
// CHECK:STDERR:        ·                                           ┃        into type implementing
// CHECK:STDERR:        ·                                           ┃        `Core.Movable`
// CHECK:STDERR:        ·                                           ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Final as HasAssociated where .A = Dynamic {}

interface RequiresMovable { require impls Core.Movable; }
// CHECK:STDERR:        ╭─┤ fail_not_bounded.carbon:[[@LINE+8]]:1
// CHECK:STDERR: ->     │ impl Dynamic as RequiresMovable {}
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: interface `RequiresMovable` being implemented requires that
// CHECK:STDERR:        ·    ┃        `Dynamic` implements `Core.Movable`
// CHECK:STDERR:        ·    ┃        [InterfaceRequireImplsNotImplemented]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Dynamic as RequiresMovable {}

// --- fail_template.carbon
library "[[@TEST_NAME]]";

import library "types";

class HoldsDynamic { var d: Dynamic; }

fn Template[template T: type](p: T*) {
  // CHECK:STDERR:        ╭─┤ fail_template.carbon:[[@LINE+19]]:3
  // CHECK:STDERR: ->     │   Require(p);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Dynamic` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Movable`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   Template(bad);
  // CHECK:STDERR:        ·   ────┬───
  // CHECK:STDERR:        ·       ╰──┤ in monomorphization of `Template(Dynamic)` here
  // CHECK:STDERR:        ·          │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ fn Require[T: Core.Movable](unused p: T*) {}
  // CHECK:STDERR:        ·    ───┬───
  // CHECK:STDERR:        ·       ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·          │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Require(p);
}

fn F(good: Final*, also_good: HoldsDynamic*, bad: Dynamic*) {
  Template(good);
  Template(also_good);
  Template(bad);
}

// --- fail_impl.carbon
library "[[@TEST_NAME]]";

class C {
  // CHECK:STDERR:        ╭─┤ fail_impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   impl as Core.Movable {}
  // CHECK:STDERR:        ·   ━━━━━━━━━━━┳━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: impl as 0 interfaces, expected 1
  // CHECK:STDERR:        ·                 ┃        [ImplOfNotOneInterface]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.Movable {}
}

class D(T: type) {}

// CHECK:STDERR:        ╭─┤ fail_impl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ impl forall [T: type] D(T) as Core.MovableImpl {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                       ┗━━┫ error: only the toolchain can implement `MovableImpl`
// CHECK:STDERR:        ·                          ┃        [ImplOfToolchainInterface]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: type] D(T) as Core.MovableImpl {}

constraint Named { extend require impls Core.Movable; }

class E {}

// CHECK:STDERR:        ╭─┤ fail_impl.carbon:[[@LINE+6]]:1
// CHECK:STDERR: ->     │ impl E as Named {}
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: impl as 0 interfaces, expected 1 [ImplOfNotOneInterface]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl E as Named {}

// --- fail_impl_complete_movable.carbon
library "[[@TEST_NAME]]";

// Only `Core` can have an impl of this interface. It has the one for arrays.
class C {}

// CHECK:STDERR:        ╭─┤ fail_impl_complete_movable.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ impl C as Core.CompleteMovableImpl {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: only the toolchain can implement `CompleteMovableImpl`
// CHECK:STDERR:        ·                  ┃        [ImplOfToolchainInterface]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl C as Core.CompleteMovableImpl {
  fn MoveTo(unused ref self, unused ref dest: Self) {}
  fn EndSource(unused ref self) {}
}

interface I {}

// CHECK:STDERR:        ╭─┤ fail_impl_complete_movable.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ impl forall [T: I] T as Core.CompleteMovableImpl {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: only the toolchain can implement `CompleteMovableImpl`
// CHECK:STDERR:        ·                  ┃        [ImplOfToolchainInterface]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: I] T as Core.CompleteMovableImpl {}

constraint Named { extend require impls Core.CompleteMovableImpl; }

class D {}

// CHECK:STDERR:        ╭─┤ fail_impl_complete_movable.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ impl D as Named {}
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: only the toolchain can implement `CompleteMovableImpl`
// CHECK:STDERR:        ·            ┃        [ImplOfToolchainInterface]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl D as Named {}
