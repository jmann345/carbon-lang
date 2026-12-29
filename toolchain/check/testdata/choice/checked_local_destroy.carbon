// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/checked_local_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/checked_local_destroy.carbon

// A borrowed argument needs a copy to initialize the payload. The checked
// function also needs to be able to destroy the local that owns the copy.

// --- fail_copy_alone.carbon
library "[[@TEST_NAME]]";

choice Opt(T: Core.Copy) { Some(value: T), None }

fn Use[T: Core.Copy](x: T) {
  // CHECK:STDERR:        ╭─┤ fail_copy_alone.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   var unused local: Opt(T) = Opt(T).Some(x);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Opt(T)` into type implementing `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused local: Opt(T) = Opt(T).Some(x);
}

// --- copy_and_destroy.carbon
library "[[@TEST_NAME]]";

choice Opt(T: Core.Copy) { Some(value: T), None }

fn Use[T: Core.Copy & Core.Destroy](x: T) {
  var unused local: Opt(T) = Opt(T).Some(x);
}

// --- fail_checked_movement.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Owner {
  int n;
  Owner(const Owner&) = default;
  ~Owner() {}
};
''';

// Copy and destruction are established by the bound. The remaining
// unsupported operation is movement by bytes.
// CHECK:STDERR:        ╭─┤ fail_checked_movement.carbon:[[@LINE+17]]:1
// CHECK:STDERR: ->     │ choice Slot(T: Core.Copy & Core.Destroy) { Empty, Full(value: T) }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `Cpp.Owner` must be copyable,
// CHECK:STDERR:        ·    ┃        destructible and movable by copying its bytes in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotSupportedInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn NeedsMove(unused x: Slot(Cpp.Owner)) {}
// CHECK:STDERR:        ·                     ┬─────────────────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of
// CHECK:STDERR:        ·                     │  │ `Slot(Cpp.Owner as Core.Copy & Core.Destroy)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type
// CHECK:STDERR:        ·                          │ `Slot(Cpp.Owner as Core.Copy & Core.Destroy)` here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Slot(T: Core.Copy & Core.Destroy) { Empty, Full(value: T) }

fn Before(unused x: Slot(i32)) {}
fn NeedsMove(unused x: Slot(Cpp.Owner)) {}
fn After(unused x: Slot(Cpp.Owner*)) {}
