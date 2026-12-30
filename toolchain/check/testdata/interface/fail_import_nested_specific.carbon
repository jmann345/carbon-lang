// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/fail_import_nested_specific.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/fail_import_nested_specific.carbon

// --- keys.carbon
library "[[@TEST_NAME]]";

class Outer(T: type) {
  interface Key {}
}

fn Pair(unused generic A: Outer(i32).Key, unused generic B: Outer(bool).Key) {}

// --- fail_use.carbon
library "[[@TEST_NAME]]";
import library "keys";

class IntKey {}
impl IntKey as Outer(i32).Key {}

class BoolKey {}
impl BoolKey as Outer(bool).Key {}

fn Test() {
  Pair(IntKey, BoolKey);
  // The same declaration of Key has different enclosing arguments here.
  // CHECK:STDERR:        ╭─┤ fail_use.carbon:[[@LINE+15]]:3
  // CHECK:STDERR: ->     │   Pair(IntKey, IntKey);
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot convert type `IntKey` into type implementing `Key`
  // CHECK:STDERR:        ·               ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ keys.carbon
  // CHECK:STDERR:        │ fn Pair(unused generic A: Outer(i32).Key, unused generic B: Outer(bool).Key) {}
  // CHECK:STDERR:        ·                                                          ┬─────────────────
  // CHECK:STDERR:        ·                                                          ╰──┤ initializing
  // CHECK:STDERR:        ·                                                             │ generic parameter
  // CHECK:STDERR:        ·                                                             │ `B` declared here
  // CHECK:STDERR:        ·                                                             │ [InitializingGenericParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Pair(IntKey, IntKey);
}
