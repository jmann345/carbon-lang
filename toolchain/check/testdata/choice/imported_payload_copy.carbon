// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/imported_payload_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/imported_payload_copy.carbon

// --- copies.carbon
library "copies";

// CHECK:STDERR:        ╷ ╭── imported from: fail_second_specific.carbon [InImport]
// CHECK:STDERR:        ├─┤ copies.carbon:[[@LINE+23]]:1
// CHECK:STDERR: ->     │ choice Duo(T: Core.Destroy) { Both(left: T, right: T), Empty }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `Code(bool)` must be copyable,
// CHECK:STDERR:        ·    ┃        destructible and movable by copying its bytes in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotSupportedInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   var unused pair: Duo(T) = Duo(T).Both(x, x);
// CHECK:STDERR:        ·                    ┬─────
// CHECK:STDERR:        ·                    ╰──┤ in monomorphization of `Duo(Code(bool) as Core.Destroy)`
// CHECK:STDERR:        ·                    │  │ here
// CHECK:STDERR:        ·                    │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                    ╰────┤ in completion of type
// CHECK:STDERR:        ·                         │ `Duo(Code(bool) as Core.Destroy)` here
// CHECK:STDERR:        ·                         │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_second_specific.carbon
// CHECK:STDERR:        │   Store(b);
// CHECK:STDERR:        ·   ──┬──
// CHECK:STDERR:        ·     ╰──┤ in monomorphization of `Store(Code(bool) as Core.Destroy)` here
// CHECK:STDERR:        ·        │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Duo(T: Core.Destroy) { Both(left: T, right: T), Empty }

fn Store[T: Core.Destroy](x: T) {
  var unused pair: Duo(T) = Duo(T).Both(x, x);
}

// --- fail_second_specific.carbon
library "[[@TEST_NAME]]";

import library "copies";

class Code(unused K: type) {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

impl Code(i32) as Core.Copy {
  fn Op(self) -> Self { return ((self as i32) + 1) as Self; }
}

// Only the middle call lacks a payload copy. Both positions in Duo
// require that operation from the same specific.
fn Use(a: Code(i32), b: Code(bool)) {
  Store(a);
  Store(b);
  Store(a);
}
