// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/observe_block.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/observe_block.carbon

// --- fail_observe_in_block.carbon
library "[[@TEST_NAME]]";

interface A {}
interface B { require impls A; }
interface C { require impls B; }

fn RequiresA[T: A](unused x: T) {}
fn F[T: C](x: T, c: bool) {
  if (c) {
    // An `observe` in a block applies until the end of the block.
    observe T impls B;
    RequiresA(x);
  }
  // The `observe` in the block doesn't apply after it.
  // CHECK:STDERR:        ╭─┤ fail_observe_in_block.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │ fn RequiresA[T: A](unused x: T) {}
  // CHECK:STDERR:        ·    ────┬────
  // CHECK:STDERR:        ·        ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·           │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   RequiresA(x);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `T` that implements `C` into type implementing
  // CHECK:STDERR:        ·      ┃        `A`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureFacetToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  RequiresA(x);
}

// --- fail_observe_in_sibling_block.carbon
library "[[@TEST_NAME]]";

interface A {}
interface B { require impls A; }
interface C { require impls B; }

fn RequiresA[T: A](unused x: T) {}
fn F[T: C](x: T, c: bool) {
  if (c) {
    observe T impls B;
    RequiresA(x);
  } else {
    // A block at the same depth is another scope.
    // CHECK:STDERR:        ╭─┤ fail_observe_in_sibling_block.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │ fn RequiresA[T: A](unused x: T) {}
    // CHECK:STDERR:        ·    ────┬────
    // CHECK:STDERR:        ·        ╰──┤ while deducing parameters of generic declared here
    // CHECK:STDERR:        ·           │ [DeductionGenericHere]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     RequiresA(x);
    // CHECK:STDERR:        ·     ┳━━━━━━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `T` that implements `C` into type
    // CHECK:STDERR:        ·        ┃        implementing `A`
    // CHECK:STDERR:        ·        ┃        [ConversionFailureFacetToFacet]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    RequiresA(x);
  }
  if (c) {
    // CHECK:STDERR:        ╭─┤ fail_observe_in_sibling_block.carbon:[[@LINE+13]]:5
    // CHECK:STDERR:        │ fn RequiresA[T: A](unused x: T) {}
    // CHECK:STDERR:        ·    ────┬────
    // CHECK:STDERR:        ·        ╰──┤ while deducing parameters of generic declared here
    // CHECK:STDERR:        ·           │ [DeductionGenericHere]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     RequiresA(x);
    // CHECK:STDERR:        ·     ┳━━━━━━━━━━━
    // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `T` that implements `C` into type
    // CHECK:STDERR:        ·        ┃        implementing `A`
    // CHECK:STDERR:        ·        ┃        [ConversionFailureFacetToFacet]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    RequiresA(x);
  }
}

// --- observe_in_loop.carbon
library "[[@TEST_NAME]]";

interface A {}
interface B { require impls A; }
interface C { require impls B; }

fn RequiresA[T: A](unused x: T) {}
fn F[T: C](x: T, c: bool) {
  while (c) {
    observe T impls B;
    RequiresA(x);
  }
}
