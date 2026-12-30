// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/custom_witness/fail_late_impl_for_declared_struct_field.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/custom_witness/fail_late_impl_for_declared_struct_field.carbon

library "[[@TEST_NAME]]";

class Item {}
class Holder { var field: {.item: Item}; }

// CHECK:STDERR:        ╭─┤ fail_late_impl_for_declared_struct_field.carbon:[[@LINE+19]]:14
// CHECK:STDERR: ->     │ fn Check() { Holder as Core.TrivialDestroy; }
// CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: found `impl` that would change the result of an earlier
// CHECK:STDERR:        ·                 ┃        use of `{.item: Item} as DestroyImpl`
// CHECK:STDERR:        ·                 ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ impl {.item: Item} as Core.DestroyImpl {
// CHECK:STDERR:        · ──────────────┬─────────────────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ min_prelude/parts/destroy.carbon
// CHECK:STDERR:        │   impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        ·   ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                             ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                                │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Check() { Holder as Core.TrivialDestroy; }

impl {.item: Item} as Core.DestroyImpl {
  fn Op(ref unused self) {}
}
