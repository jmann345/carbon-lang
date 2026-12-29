// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/fail_adapter_without_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/fail_adapter_without_copy.carbon
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/result.carbon:29:1
// CHECK:STDERR: ->     │ choice Result(T: type, E: type) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `NoCopy` must be copyable,
// CHECK:STDERR:        ·    ┃        destructible and movable by copying its bytes in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotSupportedInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_plain_adapter.carbon
// CHECK:STDERR:        │ fn Wrap(e: NoCopy) -> Core.Result(i32, NoCopy) {
// CHECK:STDERR:        ·                    ─┬─────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of `Core.Result(i32, NoCopy)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type `Core.Result(i32, NoCopy)` here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/result.carbon:29:1
// CHECK:STDERR: ->     │ choice Result(T: type, E: type) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `NoCopy` must be copyable,
// CHECK:STDERR:        ·    ┃        destructible and movable by copying its bytes in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotSupportedInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_adapter_with_destructor.carbon
// CHECK:STDERR:        │ fn Wrap(e: NoCopy) -> Core.Result(i32, NoCopy) {
// CHECK:STDERR:        ·                    ─┬─────────────────────────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of `Core.Result(i32, NoCopy)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type `Core.Result(i32, NoCopy)` here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:

// Both splits require a payload copy from the same borrowed argument.
// Neither a trivial destructor nor a user destructor supplies that copy.

// --- fail_plain_adapter.carbon
library "[[@TEST_NAME]]";

class NoCopy {
  adapt i32;
}

fn Wrap(e: NoCopy) -> Core.Result(i32, NoCopy) {
  return Core.Result(i32, NoCopy).Failure(e);
}

// --- fail_adapter_with_destructor.carbon
library "[[@TEST_NAME]]";

class NoCopy {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn Wrap(e: NoCopy) -> Core.Result(i32, NoCopy) {
  return Core.Result(i32, NoCopy).Failure(e);
}

// --- fail_empty.carbon
library "[[@TEST_NAME]]";

class A {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

// CHECK:STDERR:        ╭─┤ fail_empty.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice Opt(T: type) { Some(value: T), None }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `A` must be copyable, destructible
// CHECK:STDERR:        ·    ┃        and movable by copying its bytes in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotSupportedInSpecific]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Empty() -> Opt(A) { return Opt(A).None; }
// CHECK:STDERR:        ·            ────┬────
// CHECK:STDERR:        ·                ╰──┤ in monomorphization of `Opt(A)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·                ╰────┤ in completion of type `Opt(A)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Opt(T: type) { Some(value: T), None }

fn Empty() -> Opt(A) { return Opt(A).None; }
