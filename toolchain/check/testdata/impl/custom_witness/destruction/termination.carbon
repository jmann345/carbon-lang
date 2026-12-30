// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/destruction/termination.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/destruction/termination.carbon

// The termination rule and destruction. A user's `impl` of `Core.DestroyImpl`
// that is considered again with a growing query is an error. A type that only
// reaches itself through a pointer can be destroyed (docs/design/values.md,
// "`Core.Destroy`"): its default `DestroyImpl` comes from the toolchain, which
// no query considers again.

// --- fail_grow.carbon
library "[[@TEST_NAME]]";

class W(T: type) {}
class Box(T: type) {}
// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+7]]:67
// CHECK:STDERR: ->     │ impl forall [U: Core.Destroy] Box(U*) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                                   ━━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ warning: binding `self` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [U: Core.Destroy] Box(U*) as Core.DestroyImpl { fn Op(ref self) {} }
class X(T: type) { var b: Box(X(W(T))*); }

// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+31]]:10
// CHECK:STDERR:        │ impl forall [U: Core.Destroy] Box(U*) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        · ──┬────────────────────────────────────────────────────────
// CHECK:STDERR:        ·   ╰──┤ earlier, this `impl` was considered for `Box(X(W(()))*)` as `DestroyImpl`
// CHECK:STDERR:        ·      │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `Box(X(W(W(())))*)` as `DestroyImpl` considers
// CHECK:STDERR:        ·          │  ┃        an `impl` again with a strictly more complicated query
// CHECK:STDERR:        ·          │  ┃        [ImplLookupTermination]
// CHECK:STDERR:        ·          ╰────┤ this query has more uses of `W`, and no fewer of anything
// CHECK:STDERR:        ·               │ [ImplLookupTerminationGrown]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst58000211` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst580001EE` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { X(()) as Core.Destroy; }

// --- fail_grow_through_interface.carbon
library "[[@TEST_NAME]]";

interface I {}
impl forall [T: Core.Destroy] T as I {}
class W(T: type) {}
class Box(T: type) {}
// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+9]]:56
// CHECK:STDERR: ->     │ impl forall [U: I] Box(U*) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                        ┳━━━━━━━
// CHECK:STDERR:        ·                                                        ┗━━┫ warning: binding
// CHECK:STDERR:        ·                                                           ┃          `self`
// CHECK:STDERR:        ·                                                           ┃          unused
// CHECK:STDERR:        ·                                                           ┃          [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [U: I] Box(U*) as Core.DestroyImpl { fn Op(ref self) {} }
class X(T: type) { var b: Box(X(W(T))*); }

// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+31]]:10
// CHECK:STDERR:        │ impl forall [U: I] Box(U*) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        · ──┬─────────────────────────────────────────────
// CHECK:STDERR:        ·   ╰──┤ earlier, this `impl` was considered for `Box(X(W(()))*)` as `DestroyImpl`
// CHECK:STDERR:        ·      │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `Box(X(W(W(())))*)` as `DestroyImpl` considers
// CHECK:STDERR:        ·          │  ┃        an `impl` again with a strictly more complicated query
// CHECK:STDERR:        ·          │  ┃        [ImplLookupTermination]
// CHECK:STDERR:        ·          ╰────┤ this query has more uses of `W`, and no fewer of anything
// CHECK:STDERR:        ·               │ [ImplLookupTerminationGrown]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst78000230` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst7800020C` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { X(()) as Core.Destroy; }

// --- fail_owning_pointer.carbon
library "[[@TEST_NAME]]";

// The `impl` for `Own(Node)` asks for `Node as Core.Destroy`, which is the
// query being answered: a cycle by the acyclic rule.
class Own(T: type) { var p: T*; }
// CHECK:STDERR:        ╭─┤ fail_owning_pointer.carbon:[[@LINE+7]]:66
// CHECK:STDERR: ->     │ impl forall [T: Core.Destroy] Own(T) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                                  ━━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ warning: binding `self` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: Core.Destroy] Own(T) as Core.DestroyImpl { fn Op(ref self) {} }
class Node { var next: Own(Node); var v: (); }

// CHECK:STDERR:        ╭─┤ fail_owning_pointer.carbon:[[@LINE+21]]:10
// CHECK:STDERR:        │ impl forall [T: Core.Destroy] Own(T) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        · ─────────────────────────────┬────────────────────────────
// CHECK:STDERR:        ·                              ╰──┤ determining if this impl clause matches
// CHECK:STDERR:        ·                                 │ [ImplLookupCycleNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F() { Node as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cycle found in search for impl of `Core.Destroy` for type
// CHECK:STDERR:        ·             ┃        `Node`
// CHECK:STDERR:        ·             ┃        [ImplLookupCycle]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_owning_pointer.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { Node as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst440000C6` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { Node as Core.Destroy; }

// --- self_pointer.carbon
library "[[@TEST_NAME]]";

class N { var next: N*; }

fn F() { N as Core.Destroy; }

// --- pointer_with_destroyed_field.carbon
library "[[@TEST_NAME]]";

class Loud {
  var v: ();
  // CHECK:STDERR:        ╭─┤ pointer_with_destroyed_field.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}
class Q { var next: Q*; var l: Loud; }

fn F() { Q as Core.Destroy; }

// --- pointer_in_generic_class.carbon
library "[[@TEST_NAME]]";

class Link(T: type) { var value: T*; }
class Node { var next: Link(Node); }

fn F() { Node as Core.Destroy; }

// --- user_impl_with_pointer.carbon
library "[[@TEST_NAME]]";

class Box(T: type) { var p: Box(T)*; }
// CHECK:STDERR:        ╭─┤ user_impl_with_pointer.carbon:[[@LINE+9]]:58
// CHECK:STDERR: ->     │ impl forall [T: type] Box(T) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                          ┳━━━━━━━
// CHECK:STDERR:        ·                                                          ┗━━┫ warning: binding
// CHECK:STDERR:        ·                                                             ┃          `self`
// CHECK:STDERR:        ·                                                             ┃          unused
// CHECK:STDERR:        ·                                                             ┃          [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: type] Box(T) as Core.DestroyImpl { fn Op(ref self) {} }
class N { var b: Box(N); var next: N*; }

fn F() { N as Core.Destroy; }

// --- earlier_consideration_ended.carbon
library "[[@TEST_NAME]]";

// The `impl` for `Box(T)` is rejected for `Box(N)`, so its consideration has
// ended when the default for `Box(N)` is built, and `Box(W(N))` in the walk of
// its fields isn't compared with it.
interface J {}
class N {}
class W(T: type) {}
impl forall [T: type] W(T) as J {}
class Holder(U: type) { var p: U*; }
// CHECK:STDERR:        ╭─┤ earlier_consideration_ended.carbon:[[@LINE+7]]:73
// CHECK:STDERR: ->     │ ...[U: Core.DestroyImpl] Holder(U) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                                ━━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ warning: binding `self` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [U: Core.DestroyImpl] Holder(U) as Core.DestroyImpl { fn Op(ref self) {} }
class Box(T: type) { var h: Holder(Box(W(T))); }
// CHECK:STDERR:        ╭─┤ earlier_consideration_ended.carbon:[[@LINE+9]]:55
// CHECK:STDERR: ->     │ impl forall [T: J] Box(T) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                       ┳━━━━━━━
// CHECK:STDERR:        ·                                                       ┗━━┫ warning: binding
// CHECK:STDERR:        ·                                                          ┃          `self`
// CHECK:STDERR:        ·                                                          ┃          unused
// CHECK:STDERR:        ·                                                          ┃          [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: J] Box(T) as Core.DestroyImpl { fn Op(ref self) {} }

fn F() { Box(N) as Core.DestroyImpl; }

// --- subobject_destroy_facet.carbon
library "[[@TEST_NAME]]";

fn F[T: Core.SubobjectDestroy](unused x: T) { T as Core.Destroy; }

// --- todo_fail_generic_owning_pointer.carbon
library "[[@TEST_NAME]]";

// TODO: Reject this where it is written. `Node(T) as Core.Destroy` is a cycle
// by the acyclic rule for every `T`, but the checked generic is accepted, and
// the cycle is only found for a specific. The same query through an ordinary
// interface is rejected in the generic: for a symbolic self, lookup takes the
// toolchain's default `DestroyImpl` before considering the `impl` for `Own`.
class Own(T: type) { var p: T*; }
impl forall [T: Core.Destroy] Own(T) as Core.DestroyImpl { fn Op(unused ref self) {} }
class Node(T: type) { var next: Own(Node(T)); var v: T; }

fn H[T: Core.Destroy](unused x: T) { Node(T) as Core.Destroy; }

// --- fail_generic_owning_pointer_used.carbon
library "[[@TEST_NAME]]";

class Own(T: type) { var p: T*; }
impl forall [T: Core.Destroy] Own(T) as Core.DestroyImpl { fn Op(unused ref self) {} }
class Node(T: type) { var next: Own(Node(T)); var v: T; }

// CHECK:STDERR:        ╭─┤ fail_generic_owning_pointer_used.carbon:[[@LINE+32]]:38
// CHECK:STDERR:        │ impl forall [T: Core.Destroy] Own(T) as Core.DestroyImpl { fn Op(unused re...
// CHECK:STDERR:        · ─────────────────────────────┬────────────────────────────
// CHECK:STDERR:        ·                              ╰──┤ determining if this impl clause matches
// CHECK:STDERR:        ·                                 │ [ImplLookupCycleNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn H[T: Core.Destroy](unused x: T) { Node(T) as Core.Destroy; }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: cycle found in search for impl
// CHECK:STDERR:        ·                                         ┃        of `Core.SubobjectDestroy` for
// CHECK:STDERR:        ·                                         ┃        type `Node(())`
// CHECK:STDERR:        ·                                         ┃        [ImplLookupCycle]
// CHECK:STDERR:        │ fn G() { H(()); }
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `H(() as Core.Destroy)` here
// CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_generic_owning_pointer_used.carbon:[[@LINE+14]]:38
// CHECK:STDERR: ->     │ fn H[T: Core.Destroy](unused x: T) { Node(T) as Core.Destroy; }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: `inst4200035D` declares a
// CHECK:STDERR:        ·                                         ┃        custom implementation for
// CHECK:STDERR:        ·                                         ┃        `Core.Destroy`, but doesn't
// CHECK:STDERR:        ·                                         ┃        define `Core.Destroy.Op`
// CHECK:STDERR:        ·                                         ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        │ fn G() { H(()); }
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `H(() as Core.Destroy)` here
// CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H[T: Core.Destroy](unused x: T) { Node(T) as Core.Destroy; }
fn G() { H(()); }

// --- todo_fail_generic_grow.carbon
library "[[@TEST_NAME]]";

// TODO: Reject this where it is written, as `fail_grow` is rejected.
class W(T: type) {}
class Box(T: type) {}
impl forall [U: Core.Destroy] Box(U*) as Core.DestroyImpl { fn Op(unused ref self) {} }
class X(T: type) { var b: Box(X(W(T))*); }

fn H[T: Core.Destroy](unused x: T) { X(T) as Core.Destroy; }

// --- fail_generic_grow_used.carbon
library "[[@TEST_NAME]]";

class W(T: type) {}
class Box(T: type) {}
impl forall [U: Core.Destroy] Box(U*) as Core.DestroyImpl { fn Op(unused ref self) {} }
class X(T: type) { var b: Box(X(W(T))*); }

// CHECK:STDERR:        ╭─┤ fail_generic_grow_used.carbon:[[@LINE+50]]:38
// CHECK:STDERR:        │ impl forall [U: Core.Destroy] Box(U*) as Core.DestroyImpl { fn Op(unused r...
// CHECK:STDERR:        · ──┬────────────────────────────────────────────────────────
// CHECK:STDERR:        ·   ╰──┤ earlier, this `impl` was considered for `Box(X(W(()))*)` as `DestroyImpl`
// CHECK:STDERR:        ·      │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn H[T: Core.Destroy](unused x: T) { X(T) as Core.Destroy; }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: looking for `Box(X(W(W(())))*)`
// CHECK:STDERR:        ·                                      │  ┃        as `DestroyImpl` considers an
// CHECK:STDERR:        ·                                      │  ┃        `impl` again with a strictly
// CHECK:STDERR:        ·                                      │  ┃        more complicated query
// CHECK:STDERR:        ·                                      │  ┃        [ImplLookupTermination]
// CHECK:STDERR:        ·                                      ╰────┤ this query has more uses of `W`, and
// CHECK:STDERR:        ·                                           │ no fewer of anything
// CHECK:STDERR:        ·                                           │ [ImplLookupTerminationGrown]
// CHECK:STDERR:        │ fn G() { H(()); }
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `H(() as Core.Destroy)` here
// CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_generic_grow_used.carbon:[[@LINE+28]]:38
// CHECK:STDERR: ->     │ fn H[T: Core.Destroy](unused x: T) { X(T) as Core.Destroy; }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: `inst520002C8` declares a
// CHECK:STDERR:        ·                                         ┃        custom implementation for
// CHECK:STDERR:        ·                                         ┃        `Core.Destroy`, but doesn't
// CHECK:STDERR:        ·                                         ┃        define `Core.Destroy.Op`
// CHECK:STDERR:        ·                                         ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        │ fn G() { H(()); }
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `H(() as Core.Destroy)` here
// CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_generic_grow_used.carbon:[[@LINE+14]]:38
// CHECK:STDERR: ->     │ fn H[T: Core.Destroy](unused x: T) { X(T) as Core.Destroy; }
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: `inst520002A9` declares a
// CHECK:STDERR:        ·                                         ┃        custom implementation for
// CHECK:STDERR:        ·                                         ┃        `Core.Destroy`, but doesn't
// CHECK:STDERR:        ·                                         ┃        define `Core.Destroy.Op`
// CHECK:STDERR:        ·                                         ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        │ fn G() { H(()); }
// CHECK:STDERR:        ·          ┬
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `H(() as Core.Destroy)` here
// CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H[T: Core.Destroy](unused x: T) { X(T) as Core.Destroy; }
fn G() { H(()); }
