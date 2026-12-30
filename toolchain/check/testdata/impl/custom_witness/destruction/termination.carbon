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
// "`Core.Destroy`"), which isn't done yet: the prelude's default `DestroyImpl`
// is considered again for the pointer's subobject.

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

// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+32]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `X(W(()))` as `DestroyImpl` considers an `impl`
// CHECK:STDERR:        ·          │  ┃        again with a strictly more complicated query
// CHECK:STDERR:        ·          │  ┃        [ImplLookupTermination]
// CHECK:STDERR:        ·          ╰────┤ this query has more uses of `W`, and no fewer of anything
// CHECK:STDERR:        ·               │ [ImplLookupTerminationGrown]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ─────────┬──────────────────────────────────────────
// CHECK:STDERR:        ·            ╰──┤ earlier, this `impl` was considered for `X(())` as `DestroyImpl`
// CHECK:STDERR:        ·               │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst58000217` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `X(())` into type implementing
// CHECK:STDERR:        ·             ┃        `Core.Destroy`
// CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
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

// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+32]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `X(W(()))` as `DestroyImpl` considers an `impl`
// CHECK:STDERR:        ·          │  ┃        again with a strictly more complicated query
// CHECK:STDERR:        ·          │  ┃        [ImplLookupTermination]
// CHECK:STDERR:        ·          ╰────┤ this query has more uses of `W`, and no fewer of anything
// CHECK:STDERR:        ·               │ [ImplLookupTerminationGrown]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ─────────┬──────────────────────────────────────────
// CHECK:STDERR:        ·            ╰──┤ earlier, this `impl` was considered for `X(())` as `DestroyImpl`
// CHECK:STDERR:        ·               │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst78000235` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_grow_through_interface.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { X(()) as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `X(())` into type implementing
// CHECK:STDERR:        ·             ┃        `Core.Destroy`
// CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { X(()) as Core.Destroy; }

// --- todo_fail_self_pointer.carbon
library "[[@TEST_NAME]]";

// TODO: Accept this.
class N { var next: N*; }

// CHECK:STDERR:        ╭─┤ todo_fail_self_pointer.carbon:[[@LINE+30]]:10
// CHECK:STDERR: ->     │ fn F() { N as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `N*` as `DestroyImpl` considers an `impl` again
// CHECK:STDERR:        ·             ┃        with a strictly more complicated query
// CHECK:STDERR:        ·             ┃        [ImplLookupTermination]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ─────────────┬──────────────────────────────────────
// CHECK:STDERR:        ·                ╰──┤ earlier, this `impl` was considered for `N` as `DestroyImpl`
// CHECK:STDERR:        ·                   │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_self_pointer.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { N as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst44000015` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_self_pointer.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { N as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `N` into type implementing
// CHECK:STDERR:        ·             ┃        `Core.Destroy`
// CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { N as Core.Destroy; }

// --- todo_fail_pointer_with_destroyed_field.carbon
library "[[@TEST_NAME]]";

class Loud {
  var v: ();
  // CHECK:STDERR:        ╭─┤ todo_fail_pointer_with_destroyed_field.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}
// TODO: Accept this.
class Q { var next: Q*; var l: Loud; }

// CHECK:STDERR:        ╭─┤ todo_fail_pointer_with_destroyed_field.carbon:[[@LINE+30]]:10
// CHECK:STDERR: ->     │ fn F() { Q as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `Q*` as `DestroyImpl` considers an `impl` again
// CHECK:STDERR:        ·             ┃        with a strictly more complicated query
// CHECK:STDERR:        ·             ┃        [ImplLookupTermination]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ─────────────┬──────────────────────────────────────
// CHECK:STDERR:        ·                ╰──┤ earlier, this `impl` was considered for `Q` as `DestroyImpl`
// CHECK:STDERR:        ·                   │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_pointer_with_destroyed_field.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { Q as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst64000059` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_pointer_with_destroyed_field.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { Q as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `Q` into type implementing
// CHECK:STDERR:        ·             ┃        `Core.Destroy`
// CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { Q as Core.Destroy; }

// --- todo_fail_pointer_in_generic_class.carbon
library "[[@TEST_NAME]]";

class Link(T: type) { var value: T*; }
// TODO: Accept this.
class Node { var next: Link(Node); }

// CHECK:STDERR:        ╭─┤ todo_fail_pointer_in_generic_class.carbon:[[@LINE+30]]:10
// CHECK:STDERR: ->     │ fn F() { Node as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `Node*` as `DestroyImpl` considers an `impl`
// CHECK:STDERR:        ·             ┃        again with a strictly more complicated query
// CHECK:STDERR:        ·             ┃        [ImplLookupTermination]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ──────────┬─────────────────────────────────────────
// CHECK:STDERR:        ·             ╰──┤ earlier, this `impl` was considered for `Node` as `DestroyImpl`
// CHECK:STDERR:        ·                │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_pointer_in_generic_class.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { Node as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst54000038` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_pointer_in_generic_class.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { Node as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `Node` into type implementing
// CHECK:STDERR:        ·             ┃        `Core.Destroy`
// CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { Node as Core.Destroy; }

// --- todo_fail_user_impl_with_pointer.carbon
library "[[@TEST_NAME]]";

class Box(T: type) { var p: Box(T)*; }
// CHECK:STDERR:        ╭─┤ todo_fail_user_impl_with_pointer.carbon:[[@LINE+9]]:58
// CHECK:STDERR: ->     │ impl forall [T: type] Box(T) as Core.DestroyImpl { fn Op(ref self) {} }
// CHECK:STDERR:        ·                                                          ┳━━━━━━━
// CHECK:STDERR:        ·                                                          ┗━━┫ warning: binding
// CHECK:STDERR:        ·                                                             ┃          `self`
// CHECK:STDERR:        ·                                                             ┃          unused
// CHECK:STDERR:        ·                                                             ┃          [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: type] Box(T) as Core.DestroyImpl { fn Op(ref self) {} }
// TODO: Accept this.
class N { var b: Box(N); var next: N*; }

// CHECK:STDERR:        ╭─┤ todo_fail_user_impl_with_pointer.carbon:[[@LINE+30]]:10
// CHECK:STDERR: ->     │ fn F() { N as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: looking for `Box(N)*` as `DestroyImpl` considers an `impl`
// CHECK:STDERR:        ·             ┃        again with a strictly more complicated query
// CHECK:STDERR:        ·             ┃        [ImplLookupTermination]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ─────────────┬──────────────────────────────────────
// CHECK:STDERR:        ·                ╰──┤ earlier, this `impl` was considered for `N` as `DestroyImpl`
// CHECK:STDERR:        ·                   │ [ImplLookupTerminationEarlier]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_user_impl_with_pointer.carbon:[[@LINE+16]]:10
// CHECK:STDERR: ->     │ fn F() { N as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: `inst7400008A` declares a custom implementation for
// CHECK:STDERR:        ·             ┃        `Core.Destroy`, but doesn't define `Core.Destroy.Op`
// CHECK:STDERR:        ·             ┃        [MissingImplForCoreDestroyOp]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ todo_fail_user_impl_with_pointer.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn F() { N as Core.Destroy; }
// CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `N` into type implementing
// CHECK:STDERR:        ·             ┃        `Core.Destroy`
// CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() { N as Core.Destroy; }
