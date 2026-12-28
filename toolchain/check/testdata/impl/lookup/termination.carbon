// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/lookup/termination.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/lookup/termination.carbon

// The termination rule: considering the same `impl` again with a strictly more
// complicated query is an error. See docs/design/generics/details.md,
// "Termination rule".

// --- fail_grows_with_one_impl.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
interface B {}

// `C impls B` if `Optional(C) impls B`, if `Optional(Optional(C)) impls B`, and
// so on.
impl forall [A: type where Optional(.Self) impls B] A as B {}

class C {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_grows_with_one_impl.carbon:[[@LINE+23]]:17
  // CHECK:STDERR:        │ impl forall [A: type where Optional(.Self) impls B] A as B {}
  // CHECK:STDERR:        · ─────────────────────────┬──────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ earlier, this `impl` was considered for `C` as `B`
  // CHECK:STDERR:        ·                             │ [ImplLookupTerminationEarlier]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ({} as C) as (C as B);
  // CHECK:STDERR:        ·                 ┳━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: looking for `Optional(C)` as `B` considers an `impl`
  // CHECK:STDERR:        ·                 │  ┃        again with a strictly more complicated query
  // CHECK:STDERR:        ·                 │  ┃        [ImplLookupTermination]
  // CHECK:STDERR:        ·                 ╰────┤ this query has more uses of `Optional`, and no fewer of
  // CHECK:STDERR:        ·                      │ anything
  // CHECK:STDERR:        ·                      │ [ImplLookupTerminationGrown]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_grows_with_one_impl.carbon:[[@LINE+7]]:17
  // CHECK:STDERR: ->     │   ({} as C) as (C as B);
  // CHECK:STDERR:        ·                 ━━┳━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot convert type `C` into type implementing `B`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ({} as C) as (C as B);
}

// --- more_specialized_impl_not_considered.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
interface B {}

class D {}

impl forall [A: type where Optional(.Self) impls B] A as B {}
impl Optional(D) as B {}

fn F() {
  // OK, because the first `impl` is never considered when looking for
  // `Optional(D) impls B`.
  ({} as D) as (D as B);
}

// --- fail_grows_through_two_impls.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
class Ptr(T: type) {}
interface B {}
interface C {}

// `A impls B` if `Ptr(A) impls C`, if `Optional(Ptr(A)) impls B`, and so on.
impl forall [A: type where Ptr(.Self) impls C] A as B {}
impl forall [A: type where Optional(.Self) impls B] A as C {}

class D {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_grows_through_two_impls.carbon:[[@LINE+23]]:17
  // CHECK:STDERR:        │ impl forall [A: type where Ptr(.Self) impls C] A as B {}
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ earlier, this `impl` was considered for `D` as `B`
  // CHECK:STDERR:        ·                             │ [ImplLookupTerminationEarlier]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ({} as D) as (D as B);
  // CHECK:STDERR:        ·                 ┳━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: looking for `Optional(Ptr(D))` as `B` considers an
  // CHECK:STDERR:        ·                 │  ┃        `impl` again with a strictly more complicated query
  // CHECK:STDERR:        ·                 │  ┃        [ImplLookupTermination]
  // CHECK:STDERR:        ·                 ╰────┤ this query has more uses of `Optional`, and no fewer of
  // CHECK:STDERR:        ·                      │ anything
  // CHECK:STDERR:        ·                      │ [ImplLookupTerminationGrown]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_grows_through_two_impls.carbon:[[@LINE+7]]:17
  // CHECK:STDERR: ->     │   ({} as D) as (D as B);
  // CHECK:STDERR:        ·                 ━━┳━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot convert type `D` into type implementing `B`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ({} as D) as (D as B);
}

// --- shrinking_query_with_same_impl.carbon
library "[[@TEST_NAME]]";

class Wraps(T: type) {}
interface B {}

impl forall [T: B] Wraps(T) as B {}

class C {}
impl C as B {}

fn F() {
  // The same `impl` is considered for `Wraps(Wraps(C))` and then for
  // `Wraps(C)`, which is simpler.
  ({} as Wraps(Wraps(C))) as (Wraps(Wraps(C)) as B);
}

// --- fail_grows_in_interface_argument.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
interface ComparableTo(T: type) {}

// `U` is comparable to `T` if `U` is comparable to `Optional(T)`.
impl forall [T: type, U: ComparableTo(Optional(T))] U as ComparableTo(T) {}

class C {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_grows_in_interface_argument.carbon:[[@LINE+25]]:17
  // CHECK:STDERR:        │ impl forall [T: type, U: ComparableTo(Optional(T))] U as ComparableTo(T) {}
  // CHECK:STDERR:        · ───────────┬──────────────────────────────────────────────────────────────
  // CHECK:STDERR:        ·            ╰──┤ earlier, this `impl` was considered for `C` as `ComparableTo(C)`
  // CHECK:STDERR:        ·               │ [ImplLookupTerminationEarlier]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ({} as C) as (C as ComparableTo(C));
  // CHECK:STDERR:        ·                 ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: looking for `C` as `ComparableTo(Optional(C))`
  // CHECK:STDERR:        ·                 │  ┃        considers an `impl` again with a strictly more
  // CHECK:STDERR:        ·                 │  ┃        complicated query
  // CHECK:STDERR:        ·                 │  ┃        [ImplLookupTermination]
  // CHECK:STDERR:        ·                 ╰────┤ this query has more uses of `Optional`, and no fewer of
  // CHECK:STDERR:        ·                      │ anything
  // CHECK:STDERR:        ·                      │ [ImplLookupTerminationGrown]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_grows_in_interface_argument.carbon:[[@LINE+8]]:17
  // CHECK:STDERR: ->     │   ({} as C) as (C as ComparableTo(C));
  // CHECK:STDERR:        ·                 ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: cannot convert type `C` into type implementing
  // CHECK:STDERR:        ·                    ┃        `ComparableTo(C)`
  // CHECK:STDERR:        ·                    ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ({} as C) as (C as ComparableTo(C));
}

// --- fail_same_counts_in_other_order.carbon
library "[[@TEST_NAME]]";

class Pair(T: type, U: type) {}
class X {}
class Y {}
interface B {}

// Swapping the arguments keeps every count the same, so it is not strictly
// more complicated; the acyclic rule ends it instead.
impl forall [T: type, U: type where Pair(.Self, T) impls B] Pair(T, U) as B {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_same_counts_in_other_order.carbon:[[@LINE+24]]:26
  // CHECK:STDERR:        │ impl forall [T: type, U: type where Pair(.Self, T) impls B] Pair(T, U) as B {}
  // CHECK:STDERR:        · ──────────────────────────────────┬──────────────────────────────────────────
  // CHECK:STDERR:        ·                                   ╰──┤ determining if this impl clause matches
  // CHECK:STDERR:        ·                                   │  │ [ImplLookupCycleNote]
  // CHECK:STDERR:        ·                                   ╰────┤ determining if this impl clause matches
  // CHECK:STDERR:        ·                                        │ [ImplLookupCycleNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ({} as Pair(X, Y)) as (Pair(X, Y) as B);
  // CHECK:STDERR:        ·                          ┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                          ┗━━┫ error: cycle found in search for impl of
  // CHECK:STDERR:        ·                             ┃        `type where Pair(.Self, X) impls B` for
  // CHECK:STDERR:        ·                             ┃        type `Y`
  // CHECK:STDERR:        ·                             ┃        [ImplLookupCycle]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_same_counts_in_other_order.carbon:[[@LINE+8]]:26
  // CHECK:STDERR: ->     │   ({} as Pair(X, Y)) as (Pair(X, Y) as B);
  // CHECK:STDERR:        ·                          ┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                          ┗━━┫ error: cannot convert type `Pair(X, Y)` into type
  // CHECK:STDERR:        ·                             ┃        implementing `B`
  // CHECK:STDERR:        ·                             ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ({} as Pair(X, Y)) as (Pair(X, Y) as B);
}

// --- fail_grows_in_tuple.carbon
library "[[@TEST_NAME]]";

interface B {}
class C {}

// `C impls B` if `(C, C) impls B`, if `((C, C), (C, C)) impls B`, and so on.
impl forall [A: type where (.Self, .Self) impls B] A as B {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_grows_in_tuple.carbon:[[@LINE+20]]:17
  // CHECK:STDERR:        │ impl forall [A: type where (.Self, .Self) impls B] A as B {}
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ earlier, this `impl` was considered for `C` as `B`
  // CHECK:STDERR:        ·                             │ [ImplLookupTerminationEarlier]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ({} as C) as (C as B);
  // CHECK:STDERR:        ·                 ┳━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: looking for `(C, C)` as `B` considers an `impl`
  // CHECK:STDERR:        ·                    ┃        again with a strictly more complicated query
  // CHECK:STDERR:        ·                    ┃        [ImplLookupTermination]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_grows_in_tuple.carbon:[[@LINE+7]]:17
  // CHECK:STDERR: ->     │   ({} as C) as (C as B);
  // CHECK:STDERR:        ·                 ━━┳━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot convert type `C` into type implementing `B`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ({} as C) as (C as B);
}

// --- tuple_of_smaller_types.carbon
library "[[@TEST_NAME]]";

interface B {}
class C {}
impl C as B {}

// The same `impl` is considered for the tuple and then for its smaller
// elements.
impl forall [T: B, U: B] (T, U) as B {}

fn F() {
  let c: C = {};
  (c, (c, c)) as ((C, (C, C)) as B);
}

// --- forward_declared_impls_are_distinct.carbon
library "[[@TEST_NAME]]";

class Wrap(T: type) {}
interface X {}
class C {}

impl forall [T: type where Wrap(.Self) impls X] T as X;
impl forall [T: type] Wrap(T) as X;

fn F() {
  // OK: the second `impl` is a different declaration from the first, even
  // though neither has a definition yet.
  ({} as C) as (C as X);
}

impl forall [T: type where Wrap(.Self) impls X] T as X {}
impl forall [T: type] Wrap(T) as X {}

// --- fail_grows_with_forward_declared_impl.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
interface B {}
class C {}

impl forall [A: type where Optional(.Self) impls B] A as B;

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_grows_with_forward_declared_impl.carbon:[[@LINE+23]]:17
  // CHECK:STDERR:        │ impl forall [A: type where Optional(.Self) impls B] A as B;
  // CHECK:STDERR:        · ─────────────────────────┬─────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ earlier, this `impl` was considered for `C` as `B`
  // CHECK:STDERR:        ·                             │ [ImplLookupTerminationEarlier]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ({} as C) as (C as B);
  // CHECK:STDERR:        ·                 ┳━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: looking for `Optional(C)` as `B` considers an `impl`
  // CHECK:STDERR:        ·                 │  ┃        again with a strictly more complicated query
  // CHECK:STDERR:        ·                 │  ┃        [ImplLookupTermination]
  // CHECK:STDERR:        ·                 ╰────┤ this query has more uses of `Optional`, and no fewer of
  // CHECK:STDERR:        ·                      │ anything
  // CHECK:STDERR:        ·                      │ [ImplLookupTerminationGrown]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_grows_with_forward_declared_impl.carbon:[[@LINE+7]]:17
  // CHECK:STDERR: ->     │   ({} as C) as (C as B);
  // CHECK:STDERR:        ·                 ━━┳━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot convert type `C` into type implementing `B`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ({} as C) as (C as B);
}

impl forall [A: type where Optional(.Self) impls B] A as B {}

// --- fail_grows_with_facet_self.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
interface B {}
interface Z {}

impl forall [A: type where Optional(.Self) impls B] A as B {}

fn G[T: Z](unused x: T) {
  // CHECK:STDERR:        ╭─┤ fail_grows_with_facet_self.carbon:[[@LINE+23]]:3
  // CHECK:STDERR:        │ impl forall [A: type where Optional(.Self) impls B] A as B {}
  // CHECK:STDERR:        · ─────────────────────────┬──────────────────────────────────
  // CHECK:STDERR:        ·                          ╰──┤ earlier, this `impl` was considered for `T` as `B`
  // CHECK:STDERR:        ·                             │ [ImplLookupTerminationEarlier]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   T as B;
  // CHECK:STDERR:        ·   ┳━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: looking for `Optional(T)` as `B` considers an `impl` again with a
  // CHECK:STDERR:        ·   │  ┃        strictly more complicated query
  // CHECK:STDERR:        ·   │  ┃        [ImplLookupTermination]
  // CHECK:STDERR:        ·   ╰────┤ this query has more uses of `Optional`, and no fewer of anything
  // CHECK:STDERR:        ·        │ [ImplLookupTerminationGrown]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_grows_with_facet_self.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   T as B;
  // CHECK:STDERR:        ·   ┳━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `T` that implements `Z` into type implementing
  // CHECK:STDERR:        ·      ┃        `B`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  T as B;
}

// --- todo_monomorphization_counts_one_query_late.carbon
library "[[@TEST_NAME]]";

class Optional(T: type) {}
interface B {}
class D {}

impl forall [A: type where Optional(.Self) impls B] A as B {}
impl Optional(Optional(D)) as B {}

fn H[template T: type](unused x: T) { T as B; }

fn F() {
  // TODO: This should be rejected, as `({} as D) as (D as B)` is in ordinary
  // code: the first `impl` is considered for `D` and then for `Optional(D)`.
  // The first query of a monomorphization has no impl lookup stack entry, so
  // the termination rule only starts counting from the second query.
  H({} as D);
}
