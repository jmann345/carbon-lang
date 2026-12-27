// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/uint.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/fail_todo_nontrivial_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/fail_todo_nontrivial_payload.carbon

// --- fail_todo_class_payload.carbon
library "[[@TEST_NAME]]";

class Boxy {
  var x: i32;
}

// The payload restriction admits only scalar payload types and tuples and
// structs of them, to any depth; class-typed payloads are rejected with a
// clean diagnostic.
choice C {
  // CHECK:STDERR:        ╭─┤ fail_todo_class_payload.carbon:[[@LINE+9]]:7
  // CHECK:STDERR: ->     │   Hold(b: Boxy),
  // CHECK:STDERR:        ·       ━━━━┳━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `choice alternative payload that is not trivially copyable and destructible`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Hold(b: Boxy),
  Nothing
}

// The rejected alternative must not vanish from the scope: a later reference
// resolves to an error binding, so no confusing member-not-found diagnostic
// is produced here.
fn F(b: Boxy) -> C {
  return C.Hold(b);
}

// --- struct_payload.carbon
library "[[@TEST_NAME]]";

// A struct of admitted payload types is admitted, and so is a
// tuple of them.
choice D {
  Pair(p: {.a: i32, .b: i32}),
  Point(at: (i32, (bool, u8))),
  Nothing
}

// --- fail_generic_aggregate_of_class_payload.carbon
library "[[@TEST_NAME]]";

class Boxy {
  var x: i32;
}

// The rule is checked per specific through a tuple or struct payload.
// CHECK:STDERR:        ╭─┤ fail_generic_aggregate_of_class_payload.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice Q(T: type) { A(x: {.a: (T, i32)}), N }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `{.a: (Boxy, i32)}` is not trivially
// CHECK:STDERR:        ·    ┃        copyable and destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   var bad: Q(Boxy) = Q(Boxy).N;
// CHECK:STDERR:        ·            ───┬───
// CHECK:STDERR:        ·               ╰──┤ in monomorphization of `Q(Boxy)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·               ╰────┤ in completion of type `Q(Boxy)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Q(T: type) { A(x: {.a: (T, i32)}), N }

fn F() {
  var ok: Q((i32, bool)) = Q((i32, bool)).N;
  // CHECK:STDERR:        ╭─┤ fail_generic_aggregate_of_class_payload.carbon:[[@LINE+26]]:3
  // CHECK:STDERR: ->     │   var bad: Q(Boxy) = Q(Boxy).N;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Q(Boxy)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_generic_aggregate_of_class_payload.carbon:[[@LINE-15]]:7
  // CHECK:STDERR: ->     │   var ok: Q((i32, bool)) = Q((i32, bool)).N;
  // CHECK:STDERR:        ·       ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `ok` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_generic_aggregate_of_class_payload.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var bad: Q(Boxy) = Q(Boxy).N;
  // CHECK:STDERR:        ·       ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ warning: binding `bad` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var bad: Q(Boxy) = Q(Boxy).N;
}

// --- fail_generic_tuple_payload_mutual_recursion.carbon
library "[[@TEST_NAME]]";

// A tuple payload holding a class that is incomplete at the choice's
// definition is rejected there, before any specific is formed.
class G(T: type);
// CHECK:STDERR:        ╭─┤ fail_generic_tuple_payload_mutual_recursion.carbon:[[@LINE+12]]:22
// CHECK:STDERR:        │ class G(T: type);
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ choice P(T: type) { A(x: (G(T), i32)), N }
// CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: choice alternative payload has incomplete type
// CHECK:STDERR:        ·                         ┃        `(G(T), i32)`
// CHECK:STDERR:        ·                         ┃        [IncompleteTypeInChoicePayload]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice P(T: type) { A(x: (G(T), i32)), N }
class G(T: type) { var p: P(T); }

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_generic_tuple_payload_mutual_recursion.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var v: P(i32) = P(i32).N;
  // CHECK:STDERR:        ·       ━━━━┳━━━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `v` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var v: P(i32) = P(i32).N;
}
