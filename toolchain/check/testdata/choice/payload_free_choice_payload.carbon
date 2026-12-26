// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/payload_free_choice_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/payload_free_choice_payload.carbon

// A choice without payloads is trivially copyable and destructible, so it can be
// the payload of another choice, also through a generic choice's specific.

// --- concrete.carbon
library "[[@TEST_NAME]]";

choice Color { Red, Green }
choice Shape { Dot(c: Color), Line(len: i32, c: Color), Empty }

fn Make() -> Shape {
  return Shape.Line(3, Color.Green);
}

fn ColorOf(s: Shape) -> Color {
  if (let .Dot(c: Color) = s) { return c; }
  if (let .Line(_: i32, c: Color) = s) { return c; }
  return Color.Red;
}

// --- generic_specific.carbon
library "[[@TEST_NAME]]";

choice Tag { A, B }
choice Box(T: type) { Full(v: T), Nothing }

fn Wrap(t: Tag) -> Box(Tag) {
  return Box(Tag).Full(t);
}

// --- fail_choice_with_payload.carbon
library "[[@TEST_NAME]]";

// A choice with a payload is still not admitted.
choice In { V(x: i32) }
// CHECK:STDERR:        ╭─┤ fail_choice_with_payload.carbon:[[@LINE+9]]:15
// CHECK:STDERR: ->     │ choice Out { W(i: In) }
// CHECK:STDERR:        ·               ━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `choice alternative payload that is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Out { W(i: In) }

// --- fail_generic_choice_with_payload.carbon
library "[[@TEST_NAME]]";

choice In { V(x: i32) }
// CHECK:STDERR:        ╭─┤ fail_generic_choice_with_payload.carbon:[[@LINE+28]]:1
// CHECK:STDERR: ->     │ choice Box(T: type) { Full(v: T), Nothing }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `In` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Wrap(i: In) -> Box(In) {
// CHECK:STDERR:        ·                ─────┬────
// CHECK:STDERR:        ·                     ╰──┤ in monomorphization of `Box(In)` here
// CHECK:STDERR:        ·                     │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                     ╰────┤ in completion of type `Box(In)` here
// CHECK:STDERR:        ·                          │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_generic_choice_with_payload.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice Box(T: type) { Full(v: T), Nothing }
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `In` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   return Box(In).Full(i);
// CHECK:STDERR:        ·          ──────┬─────
// CHECK:STDERR:        ·                ╰──┤ in monomorphization of `Full(In)` here
// CHECK:STDERR:        ·                   │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Box(T: type) { Full(v: T), Nothing }

fn Wrap(i: In) -> Box(In) {
  return Box(In).Full(i);
}
