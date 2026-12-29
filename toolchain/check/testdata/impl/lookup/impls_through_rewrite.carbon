// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/lookup/impls_through_rewrite.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/lookup/impls_through_rewrite.carbon

// --- member_rewritten_to_self.carbon
library "[[@TEST_NAME]]";

// `T.Result impls Des` holds when `T.Result` is rewritten to `T` and
// `T impls Des`.
interface Add(U: type) { let Result: type; }
interface Des {}

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

fn F[T: Add(()) where .Result = .Self and .Self impls Des](x: T) { NeedP(x); }

// --- member_rewritten_to_self_deduced_argument.carbon
library "[[@TEST_NAME]]";

interface Add(U: type) { let Result: type; }
interface Des {}

interface Q(U: type) {}
impl forall [U: type, T: Add(U) where .Result impls Des] T as Q(U) {}
fn NeedQ[T: Q(())](_: T) {}

fn F[T: Add(()) where .Result = .Self and .Self impls Des](x: T) { NeedQ(x); }

// --- member_rewritten_to_self_impls_through_require.carbon
library "[[@TEST_NAME]]";

// `T impls Des` comes from what `HasDes` requires directly.
interface Add(U: type) { let Result: type; }
interface Des {}
interface HasDes { require impls Des; }

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

fn F[T: Add(()) where .Result = .Self and .Self impls HasDes](x: T) { NeedP(x); }

// --- member_rewritten_to_self_as_type.carbon
library "[[@TEST_NAME]]";

interface Add(U: type) { let Result: type; }
interface Des {}

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

fn F[T: Add(()) where .Result = (.Self as type) and .Self impls Des](x: T) {
  NeedP(x);
}

// --- member_rewritten_to_other_facet.carbon
library "[[@TEST_NAME]]";

// `T.Result` is `U`, so it implements what `U` does.
interface Add(U: type) { let Result: type; }
interface Des {}

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

fn F[U: Des, T: Add(()) where .Result = U](x: T) { NeedP(x); }

// --- member_rewritten_to_other_facet_with_other_impls.carbon
library "[[@TEST_NAME]]";

// The query also has a source for `U` for another interface, `Other`. What `U`
// implements is still found.
interface Add(U: type) { let Result: type; }
interface Des {}
interface Other {}

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

fn F[U: Des, T: Add(()) where .Result = U and .Result impls Other](x: T) {
  NeedP(x);
}

// --- fail_member_rewritten_to_self_without_impls.carbon
library "[[@TEST_NAME]]";

interface Add(U: type) { let Result: type; }
interface Des {}

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

// CHECK:STDERR:        ╭─┤ fail_member_rewritten_to_self_without_impls.carbon:[[@LINE+14]]:48
// CHECK:STDERR:        │ fn NeedP[T: P](_: T) {}
// CHECK:STDERR:        ·    ──┬──
// CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·         │ [DeductionGenericHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F[T: Add(()) where .Result = .Self](x: T) { NeedP(x); }
// CHECK:STDERR:        ·                                                ━━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: cannot convert type `T` that implements
// CHECK:STDERR:        · ┃        `Add(()) where .(Add(()).Result) = .Self` into type implementing `P`
// CHECK:STDERR:        · ┃        [ConversionFailureFacetToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[T: Add(()) where .Result = .Self](x: T) { NeedP(x); }

// --- fail_member_rewritten_to_other_facet_without_impls.carbon
library "[[@TEST_NAME]]";

interface Add(U: type) { let Result: type; }
interface Des {}

interface P {}
impl forall [T: Add(()) where .Result impls Des] T as P {}
fn NeedP[T: P](_: T) {}

// CHECK:STDERR:        ╭─┤ fail_member_rewritten_to_other_facet_without_impls.carbon:[[@LINE+14]]:53
// CHECK:STDERR:        │ fn NeedP[T: P](_: T) {}
// CHECK:STDERR:        ·    ──┬──
// CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·         │ [DeductionGenericHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F[U: type, T: Add(()) where .Result = U](x: T) { NeedP(x); }
// CHECK:STDERR:        ·                                                     ━━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: cannot convert type `T` that implements
// CHECK:STDERR:        · ┃        `Add(()) where .(Add(()).Result) = U` into type implementing `P`
// CHECK:STDERR:        · ┃        [ConversionFailureFacetToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[U: type, T: Add(()) where .Result = U](x: T) { NeedP(x); }
