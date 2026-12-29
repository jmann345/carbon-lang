// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/recursive_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/recursive_layout.carbon

// --- fail_direct.carbon
library "[[@TEST_NAME]]";

// Substitution reveals a by-value field of the type being completed.
// CHECK:STDERR:        ╭─┤ fail_direct.carbon:[[@LINE+19]]:42
// CHECK:STDERR: ->     │ class Node(template B: type) { var link: B.Item; }
// CHECK:STDERR:        ·       ──┬─                               ┳━━━━━
// CHECK:STDERR:        ·         │                                ┗━━┫ error: `B.Item` evaluates to
// CHECK:STDERR:        ·         │                                   ┃        incomplete type
// CHECK:STDERR:        ·         │                                   ┃        `Node(Bind)`
// CHECK:STDERR:        ·         │                                   ┃        [IncompleteTypeInMonomorphization]
// CHECK:STDERR:        ·         ╰─────────────────────────────────────┤ object layout of `Node(Bind)` is
// CHECK:STDERR:        ·                                               │ still being computed
// CHECK:STDERR:        ·                                               │ [SpecificLayoutInProgress]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Need(unused node: Node(Bind)) {}
// CHECK:STDERR:        ·                ────────┬───────
// CHECK:STDERR:        ·                        ╰──┤ in monomorphization of `Node(Bind)` here
// CHECK:STDERR:        ·                        │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                        ╰────┤ in completion of type `Node(Bind)` here
// CHECK:STDERR:        ·                             │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Node(template B: type) { var link: B.Item; }
class Bind { alias Item = Node(Self); }

fn Need(unused node: Node(Bind)) {}

// --- fail_through_choice.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_through_choice.carbon:[[@LINE+50]]:25
// CHECK:STDERR: ->     │ choice P(T: type) { Node(item: T), End }
// CHECK:STDERR:        ·                         ━━┳━━━━━━
// CHECK:STDERR:        ·                           ┗━━┫ error: `T` evaluates to incomplete type `G(Bind)`
// CHECK:STDERR:        ·                              ┃        [IncompleteTypeInMonomorphization]
// CHECK:STDERR:        │ class G(template B: type) { var back: P(B.Item); }
// CHECK:STDERR:        ·       ┬                               ┬────────
// CHECK:STDERR:        ·       ╰──────────────────────────────────┤ object layout of `G(Bind)` is still
// CHECK:STDERR:        ·                                       │  │ being computed
// CHECK:STDERR:        ·                                       │  │ [SpecificLayoutInProgress]
// CHECK:STDERR:        ·                                       ╰────┤ in monomorphization of `P(G(Bind))`
// CHECK:STDERR:        ·                                       │    │ here
// CHECK:STDERR:        ·                                       │    │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                                       ╰──────┤ in completion of type
// CHECK:STDERR:        ·                                              │ `P(G(Bind))` here
// CHECK:STDERR:        ·                                              │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Need(unused g: G(Bind)) {}
// CHECK:STDERR:        ·                ─────┬────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of `G(Bind)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type `G(Bind)` here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_through_choice.carbon:[[@LINE+25]]:1
// CHECK:STDERR: ->     │ choice P(T: type) { Node(item: T), End }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                     ┗━━┫ error: `(T,)` evaluates to incomplete type `(G(Bind),)`
// CHECK:STDERR:        ·                        ┃        [IncompleteTypeInMonomorphization]
// CHECK:STDERR:        │ class G(template B: type) { var back: P(B.Item); }
// CHECK:STDERR:        ·       ┬                               ┬────────
// CHECK:STDERR:        ·       ╰──────────────────────────────────┤ object layout of `G(Bind)` is still
// CHECK:STDERR:        ·                                       │  │ being computed
// CHECK:STDERR:        ·                                       │  │ [SpecificLayoutInProgress]
// CHECK:STDERR:        ·                                       ╰────┤ in monomorphization of `P(G(Bind))`
// CHECK:STDERR:        ·                                       │    │ here
// CHECK:STDERR:        ·                                       │    │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                                       ╰──────┤ in completion of type
// CHECK:STDERR:        ·                                              │ `P(G(Bind))` here
// CHECK:STDERR:        ·                                              │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn Need(unused g: G(Bind)) {}
// CHECK:STDERR:        ·                ─────┬────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of `G(Bind)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type `G(Bind)` here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice P(T: type) { Node(item: T), End }
class G(template B: type) { var back: P(B.Item); }
class Bind { alias Item = G(Self); }

fn Need(unused g: G(Bind)) {}

// --- through_pointer.carbon
library "[[@TEST_NAME]]";

// A pointer does not require the layout of its pointee.
choice P(T: type) { Node(item: T), End }
class G(template B: type) { var back: P(B.Item); }
class Bind { alias Item = G(Self)*; }

fn Need(unused g: G(Bind)) {}

// --- speculative.carbon
library "[[@TEST_NAME]]";

// An incomplete target cannot match the structural constraint. The next
// candidate accepts it, and Field has no by-value dependency on Node.
template constraint HasGet {
  fn Get(self) -> i32;
}
interface Marker {}
match_first {
  impl forall [template T: HasGet] T as Marker {}
  impl forall [template T: type] T as Marker {}
}

class Field(T: Marker) { var n: i32; }
class Node(template B: type) { var field: Field(B.Item); }
class Bind { alias Item = Node(Self); }

fn Read(node: Node(Bind)) -> i32 { return node.field.n; }
