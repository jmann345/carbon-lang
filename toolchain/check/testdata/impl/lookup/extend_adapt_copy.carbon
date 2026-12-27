// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/lookup/extend_adapt_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/lookup/extend_adapt_copy.carbon

// --- fail_plain_extend_impl.carbon
library "[[@TEST_NAME]]";

interface Named {}

class Handle {
  adapt (i32, i32);
  extend impl as Named {}
}

fn Test() {
  Handle as Named;
  // Extending Named alone gives Handle no access to the tuple's Copy impl.
  // CHECK:STDERR:        ╭─┤ fail_plain_extend_impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Handle as Core.Copy;
  // CHECK:STDERR:        ·   ━━━┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot convert type `Handle` into type implementing `Core.Copy`
  // CHECK:STDERR:        ·         ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Handle as Core.Copy;
}

// --- fail_plain_adapt_copy_class.carbon
library "[[@TEST_NAME]]";

interface Named {}

class Item {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self; }
}

class Plain {
  adapt Item;
  extend impl as Named {}
}

class Extended {
  extend adapt Item;
  extend impl as Named {}
}

class Explicit {
  adapt Item;
  extend impl as Core.Copy { fn Op(self) -> Self; }
}

fn Test() {
  Extended as Core.Copy;
  Explicit as Core.Copy;
  // Plain neither inherits Item's Copy impl nor supplies its own.
  // CHECK:STDERR:        ╭─┤ fail_plain_adapt_copy_class.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Plain as Core.Copy;
  // CHECK:STDERR:        ·   ━━━━┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot convert type `Plain` into type implementing `Core.Copy`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Plain as Core.Copy;
}

// --- fail_adapt_noncopyable_class.carbon
library "[[@TEST_NAME]]";

class Item { var n: i32; }
class Wrapped { extend adapt Item; }

// Returning x requires a copy. Lookup stops at Item, which has no Copy impl.
// CHECK:STDERR:        ╭─┤ fail_adapt_noncopyable_class.carbon:[[@LINE+8]]:46
// CHECK:STDERR: ->     │ fn Duplicate(x: Wrapped) -> Wrapped { return x; }
// CHECK:STDERR:        ·                                              ┳
// CHECK:STDERR:        ·                                              ┗━━┫ error: cannot copy value of
// CHECK:STDERR:        ·                                                 ┃        type `Wrapped`
// CHECK:STDERR:        ·                                                 ┃        [CopyOfUncopyableType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Duplicate(x: Wrapped) -> Wrapped { return x; }

// --- fail_adapt_tuple_constraint.carbon
library "[[@TEST_NAME]]";

class Item { var n: i32; }
class Pair(T: type) { extend adapt (T, i32); }

fn Test() {
  Pair(i32) as Core.Copy;
  // The tuple's Copy impl requires both elements to implement Copy.
  // CHECK:STDERR:        ╭─┤ fail_adapt_tuple_constraint.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Pair(Item) as Core.Copy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Pair(Item)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Copy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Pair(Item) as Core.Copy;
}

// --- fail_adapt_checked_unconstrained.carbon
library "[[@TEST_NAME]]";

class Pair(T: type) { extend adapt (T, i32); }

fn Bounded(generic T: Core.Copy) { Pair(T) as Core.Copy; }

// Checking this definition requires evidence that T implements Copy.
// CHECK:STDERR:        ╭─┤ fail_adapt_checked_unconstrained.carbon:[[@LINE+8]]:33
// CHECK:STDERR: ->     │ fn Unbounded(generic T: type) { Pair(T) as Core.Copy; }
// CHECK:STDERR:        ·                                 ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: cannot convert type `Pair(T)` into
// CHECK:STDERR:        ·                                    ┃        type implementing `Core.Copy`
// CHECK:STDERR:        ·                                    ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Unbounded(generic T: type) { Pair(T) as Core.Copy; }

// --- fail_adapt_conditional_impl.carbon
library "[[@TEST_NAME]]";

class Item { var n: i32; }
class Wrapped(unused T: type) { extend adapt Item; }

impl forall [T: Core.Copy] Wrapped(T) as Core.Copy {
  fn Op(self) -> Self;
}

fn Test() {
  Wrapped(i32) as Core.Copy;
  // Item fails the direct impl's constraint and provides no inherited impl.
  // CHECK:STDERR:        ╭─┤ fail_adapt_conditional_impl.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   Wrapped(Item) as Core.Copy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Wrapped(Item)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Copy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Wrapped(Item) as Core.Copy;
}

// --- fail_adapt_copy_before_definition.carbon
library "[[@TEST_NAME]]";

class Wrapper { extend adapt i32; }
impl Wrapper as Core.Copy;

// The declared impl takes precedence. Its Op is unavailable until defined.
// CHECK:STDERR:        ╭─┤ fail_adapt_copy_before_definition.carbon:[[@LINE+9]]:46
// CHECK:STDERR: ->     │ fn Duplicate(x: Wrapper) -> Wrapper { return x.(Core.Copy.Op)(); }
// CHECK:STDERR:        ·                                              ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                              ┗━━┫ error: accessing member from
// CHECK:STDERR:        ·                                                 ┃        impl before it has a
// CHECK:STDERR:        ·                                                 ┃        defined value
// CHECK:STDERR:        ·                                                 ┃        [ImplAccessMemberBeforeSet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Duplicate(x: Wrapper) -> Wrapper { return x.(Core.Copy.Op)(); }

impl Wrapper as Core.Copy { fn Op(self) -> Self; }

// --- fail_adapt_copy_late_impl.carbon
library "[[@TEST_NAME]]";

class Wrapper { extend adapt i32; }

fn Test() {
  // The later impl would change this earlier lookup through i32.
  // CHECK:STDERR:        ╭─┤ fail_adapt_copy_late_impl.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   Wrapper as Core.Copy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: found `impl` that would change the result of an earlier use of
  // CHECK:STDERR:        ·      ┃        `Wrapper as Copy`, which found no `impl`
  // CHECK:STDERR:        ·      ┃        [PoisonedImplLookupEmptyResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl Wrapper as Core.Copy { fn Op(self) -> Self; }
  // CHECK:STDERR:        · ─────────────┬─────────────
  // CHECK:STDERR:        ·              ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·                 │ [PoisonedImplLookupEmptyResultNoteBadImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Wrapper as Core.Copy;
}

impl Wrapper as Core.Copy { fn Op(self) -> Self; }

// --- fail_adapt_copy_late_inner_impl.carbon
library "[[@TEST_NAME]]";

class Inner { extend adapt i32; }
class Outer { extend adapt Inner; }

fn Test() {
  // The later impl for Inner conflicts even though only Outer is queried.
  // CHECK:STDERR:        ╭─┤ fail_adapt_copy_late_inner_impl.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   Outer as Core.Copy;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: found `impl` that would change the result of an earlier use of
  // CHECK:STDERR:        ·      ┃        `Inner as Copy`, which found no `impl`
  // CHECK:STDERR:        ·      ┃        [PoisonedImplLookupEmptyResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl Inner as Core.Copy { fn Op(self) -> Self; }
  // CHECK:STDERR:        · ────────────┬────────────
  // CHECK:STDERR:        ·             ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·                │ [PoisonedImplLookupEmptyResultNoteBadImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Outer as Core.Copy;
}

impl Inner as Core.Copy { fn Op(self) -> Self; }

// --- adapter_source.carbon
library "[[@TEST_NAME]]";

interface Named {}

class Plain {
  adapt i32;
  extend impl as Named {}
}

class Extended {
  extend adapt i32;
  extend impl as Named {}
}

// --- fail_adapt_import_chain.carbon
library "[[@TEST_NAME]]";

import library "adapter_source";

class Outer { extend adapt Plain; }

fn Test() {
  Extended as Core.Copy;
  // Lookup stops at the imported plain adapter before reaching i32.
  // CHECK:STDERR:        ╭─┤ fail_adapt_import_chain.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Outer as Core.Copy;
  // CHECK:STDERR:        ·   ━━━━┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot convert type `Outer` into type implementing `Core.Copy`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Outer as Core.Copy;
}
