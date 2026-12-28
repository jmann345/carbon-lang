// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/fail_generic_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/fail_generic_payload.carbon

// --- fail_not_trivial_in_specific.carbon
library "[[@TEST_NAME]]";

// SF-6 enforcement moves to monomorphization for symbolic payload types
// (fork/w5-s3/plan.md §2.3): `P(C)`'s substituted payload element `C` is not
// trivially copyable and destructible, so the specific fails to resolve at
// the use that forces it — the recorded trade is that only such a use is
// diagnosed: the error is at the declaration, and its labels name the use (the
// `IncompleteTypeInMonomorphization` placement precedent).
class C {}

// CHECK:STDERR:        ╭─┤ fail_not_trivial_in_specific.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice P(T: type) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `C` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   var p: P(C);
// CHECK:STDERR:        ·          ──┬─
// CHECK:STDERR:        ·            ╰──┤ in monomorphization of `P(C)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·            ╰────┤ in completion of type `P(C)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice P(T: type) {
  Wrap(a: T),
  None
}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_not_trivial_in_specific.carbon:[[@LINE+27]]:3
  // CHECK:STDERR: ->     │   var p: P(C);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `P(C)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.DefaultOrUnformed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_not_trivial_in_specific.carbon:[[@LINE+19]]:3
  // CHECK:STDERR: ->     │   var p: P(C);
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `P(C)` into type implementing `Core.Destroy`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_not_trivial_in_specific.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var p: P(C);
  // CHECK:STDERR:        ·       ━━━┳━━━
  // CHECK:STDERR:        ·          ┗━━┫ warning: binding `p` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var p: P(C);
}

// --- fail_mutual_by_value_recursion.carbon
library "[[@TEST_NAME]]";

// Mutual by-value generic recursion between a choice payload and a class
// field: the payload names a specific of a class that is only forward
// declared at the choice definition, so it cannot complete — dependently or
// otherwise — and the definition-time completion requirement rejects the
// alternative with the incomplete-payload diagnostic (the class-field
// precedent), instead of CHECK-failing on the payload tuple's forced
// completion. The rejected alternative gets an error binding; the remaining
// payload-free choice monomorphizes cleanly.
class G(T: type);

choice P(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_mutual_by_value_recursion.carbon:[[@LINE+11]]:4
  // CHECK:STDERR:        │ class G(T: type);
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   A(x: G(T)),
  // CHECK:STDERR:        ·    ━━━━┳━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: choice alternative payload has incomplete type `G(T)`
  // CHECK:STDERR:        ·           ┃        [IncompleteTypeInChoicePayload]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  A(x: G(T)),
  B
}

class G(T: type) {
  var p: P(T);
}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_mutual_by_value_recursion.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   var p: P(i32);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `P(i32)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.DefaultOrUnformed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_mutual_by_value_recursion.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var p: P(i32);
  // CHECK:STDERR:        ·       ━━━━┳━━━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `p` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var p: P(i32);
}

// --- fail_self_dependent.carbon
library "[[@TEST_NAME]]";

// A payload that holds the choice being defined by value, here in a tuple,
// would make the choice contain itself, and is rejected at the definition.
// A pointer to it is fine (see `self_pointer` below).
choice P(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_self_dependent.carbon:[[@LINE+8]]:4
  // CHECK:STDERR: ->     │   A(x: (T, Self)),
  // CHECK:STDERR:        ·    ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·       ┃        `choice alternative payload with Self-dependent type`
  // CHECK:STDERR:        ·       ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  A(x: (T, Self)),
  B
}

// --- fail_self_by_value.carbon
library "[[@TEST_NAME]]";

// A payload that is the choice itself is rejected.
choice F {
  // CHECK:STDERR:        ╭─┤ fail_self_by_value.carbon:[[@LINE+8]]:4
  // CHECK:STDERR: ->     │   X(a: Self),
  // CHECK:STDERR:        ·    ┳━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·       ┃        `choice alternative payload with Self-dependent type`
  // CHECK:STDERR:        ·       ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  X(a: Self),
  Y
}

// --- fail_self_in_struct.carbon
library "[[@TEST_NAME]]";

// A struct payload that holds the choice by value is rejected, even next to a
// pointer to it.
choice B {
  // CHECK:STDERR:        ╭─┤ fail_self_in_struct.carbon:[[@LINE+8]]:4
  // CHECK:STDERR: ->     │   X(s: {.n: B*, .v: B}),
  // CHECK:STDERR:        ·    ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·       ┃        `choice alternative payload with Self-dependent type`
  // CHECK:STDERR:        ·       ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  X(s: {.n: B*, .v: B}),
  Y
}
