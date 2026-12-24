// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/import_indirect.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/import_indirect.carbon
// CHECK:STDERR:        ╷ ╭── imported from: fail_error_in_indirect_import.carbon [InImport]
// CHECK:STDERR:        │ ├── imported from: imports_impls.carbon [InImport]
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/array.carbon:18:22
// CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_error_in_indirect_import.carbon
// CHECK:STDERR:        │   var unused x: (Negative as SizeInterface).Size;
// CHECK:STDERR:        ·                 ──────────────┬─────────────────
// CHECK:STDERR:        ·                               ╰──┤ in monomorphization of `array(i32, -1)` here
// CHECK:STDERR:        ·                               │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                               ╰────┤ in completion of type `array(i32, -1)` here
// CHECK:STDERR:        ·                                    │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_error_two_imports_away.carbon [InImport]
// CHECK:STDERR:        │ ├── imported from: imports_imports_impls.carbon [InImport]
// CHECK:STDERR:        │ ├── imported from: imports_impls.carbon [InImport]
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/array.carbon:18:22
// CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_error_two_imports_away.carbon
// CHECK:STDERR:        │   var unused x: (NegativeAgain as SizeInterfaceAgain).Size;
// CHECK:STDERR:        ·                 ──────────────┬───────────────────────────
// CHECK:STDERR:        ·                               ╰──┤ in monomorphization of `array(i32, -1)` here
// CHECK:STDERR:        ·                               │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                               ╰────┤ in completion of type `array(i32, -1)` here
// CHECK:STDERR:        ·                                    │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:

// Impl lookup finds an `impl` in a library that this file only imports through
// other libraries. A diagnostic can point there.

// --- impls.carbon

library "[[@TEST_NAME]]";

interface HasSize { let Size: type; }
interface Named { fn Name() -> i32; }

class Owner(N: Core.IntLiteral) {}
impl forall [N: Core.IntLiteral] Owner(N) as HasSize
    where .Size = array(i32, N) {}
final impl forall [N: Core.IntLiteral] Owner(N) as Named {
  fn Name() -> i32 { return 1; }
}

// --- imports_impls.carbon

library "[[@TEST_NAME]]";

import library "impls";

alias Negative = Owner(-1);
alias SizeInterface = HasSize;
alias NamedInterface = Named;

// --- imports_imports_impls.carbon

library "[[@TEST_NAME]]";

import library "imports_impls";

alias NegativeAgain = Negative;
alias SizeInterfaceAgain = SizeInterface;

// --- fail_error_in_indirect_import.carbon

library "[[@TEST_NAME]]";

import library "imports_impls";

fn F() {
  var unused x: (Negative as SizeInterface).Size;
}

// --- fail_error_two_imports_away.carbon

library "[[@TEST_NAME]]";

import library "imports_imports_impls";

fn F() {
  var unused x: (NegativeAgain as SizeInterfaceAgain).Size;
}

// --- fail_note_in_indirect_import.carbon

library "[[@TEST_NAME]]";

import library "imports_impls";

// CHECK:STDERR:        ╭─┤ fail_note_in_indirect_import.carbon:[[@LINE+21]]:1
// CHECK:STDERR: ->     │ impl Negative as NamedInterface {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: orphan `impl` found; something in the self-type or constraint must
// CHECK:STDERR:        ·    ┃        be defined in the same file
// CHECK:STDERR:        ·    ┃        [ImplIsOrphan]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_note_in_indirect_import.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ impl Negative as NamedInterface {
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: `impl` will never be used
// CHECK:STDERR:        ·                    ┃        [ImplFinalOverlapsNonFinal]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ impls.carbon
// CHECK:STDERR:        │ final impl forall [N: Core.IntLiteral] Owner(N) as Named {
// CHECK:STDERR:        · ────────────────────┬─────────────────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ `final impl` declared here would always be used instead
// CHECK:STDERR:        ·                        │ [ImplFinalOverlapsNonFinalNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl Negative as NamedInterface {
  fn Name() -> i32 { return 2; }
}
