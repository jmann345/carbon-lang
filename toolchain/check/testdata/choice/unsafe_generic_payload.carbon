// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/unsafe_generic_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/unsafe_generic_payload.carbon

// --- inner.carbon
library "inner";

class Token {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return ((self as i32) + 1) as Self; }
  }
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}

choice Inner(T: type) { Some(t: T), None }

// --- scalar.carbon
library "[[@TEST_NAME]]";

import library "inner";

choice Outer(T: type) { Full(x: Inner(i32)), Empty }
fn Need(unused arg: Outer(Token)) {}

// --- fail_todo_fixed.carbon
library "[[@TEST_NAME]]";

import library "inner";

// The outer constructor knows its field type at the declaration.
// CHECK:STDERR:        ╭─┤ fail_todo_fixed.carbon:[[@LINE+9]]:29
// CHECK:STDERR: ->     │ choice Outer(T: type) { Full(x: Inner(Token)), Empty }
// CHECK:STDERR:        ·                             ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `generic choice containing a choice that needs to copy or destroy a payload stored as bytes`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Outer(T: type) { Full(x: Inner(Token)), Empty }

// --- fail_specific.carbon
library "[[@TEST_NAME]]";

import library "inner";

// Box has Copy, but copying the inner choice skips Token's Copy.
class Box {
  var inner: Inner(Token);
  impl as Core.Copy {
    fn Op(self) -> Self { return {.inner = self.inner}; }
  }
}

// CHECK:STDERR:        ╭─┤ fail_specific.carbon:[[@LINE+16]]:1
// CHECK:STDERR: ->     │ choice Outer(T: Core.Copy & Core.Destroy) { Full(x: T), Empty }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `Token` is not trivially copyable
// CHECK:STDERR:        ·    ┃        and destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        │ fn Need(unused arg: Outer(Box)) {}
// CHECK:STDERR:        ·                ┬──────────────
// CHECK:STDERR:        ·                ╰──┤ in monomorphization of
// CHECK:STDERR:        ·                │  │ `Outer(Box as Core.Copy & Core.Destroy)` here
// CHECK:STDERR:        ·                │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                ╰────┤ in completion of type
// CHECK:STDERR:        ·                     │ `Outer(Box as Core.Copy & Core.Destroy)` here
// CHECK:STDERR:        ·                     │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Outer(T: Core.Copy & Core.Destroy) { Full(x: T), Empty }
fn Need(unused arg: Outer(Box)) {}

// --- fail_pointer.carbon
library "[[@TEST_NAME]]";

class Owner {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 1}; }
  }
}

class Local { var n: i32; }
impl Local* as Core.DestroyImpl {
  fn Op(ref unused self) {}
}

// CHECK:STDERR:        ╭─┤ fail_pointer.carbon:[[@LINE+18]]:1
// CHECK:STDERR: ->     │ choice Pair(T: type, U: Core.Copy & Core.Destroy) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `Local*` is not trivially copyable
// CHECK:STDERR:        ·    ┃        and destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn NeedsDrop(unused pair: Pair(Local*, Owner)) {}
// CHECK:STDERR:        ·                     ┬────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of
// CHECK:STDERR:        ·                     │  │ `Pair(Local*, Owner as Core.Copy & Core.Destroy)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type
// CHECK:STDERR:        ·                          │ `Pair(Local*, Owner as Core.Copy & Core.Destroy)`
// CHECK:STDERR:        ·                          │ here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Pair(T: type, U: Core.Copy & Core.Destroy) {
  Both(p: T, owner: U),
  Empty
}

// The first parameter uses a direct store. A user destructor on a pointer
// makes that unsafe, even when the surrounding object is copied correctly.
fn Plain(unused pair: Pair(i32*, Owner)) {}
fn NeedsDrop(unused pair: Pair(Local*, Owner)) {}
