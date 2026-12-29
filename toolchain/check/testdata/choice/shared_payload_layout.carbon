// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/shared_payload_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/shared_payload_layout.carbon

// --- fail_shared.carbon
library "[[@TEST_NAME]]";

// These alternatives have the same payload layout. Completing one choice
// must not suppress the check on the other declaration.
class C {}

// CHECK:STDERR:        ╭─┤ fail_shared.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice A(T: type) { X(v: T), N }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `C` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn F(unused a: A(C)) {}
// CHECK:STDERR:        ·             ───┬───
// CHECK:STDERR:        ·                ╰──┤ in monomorphization of `A(C)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·                ╰────┤ in completion of type `A(C)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice A(T: type) { X(v: T), N }
// CHECK:STDERR:        ╭─┤ fail_shared.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice B(T: type) { X(v: T), N }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `C` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn G(unused b: B(C)) {}
// CHECK:STDERR:        ·             ───┬───
// CHECK:STDERR:        ·                ╰──┤ in monomorphization of `B(C)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·                ╰────┤ in completion of type `B(C)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice B(T: type) { X(v: T), N }

fn F(unused a: A(C)) {}
fn G(unused b: B(C)) {}
