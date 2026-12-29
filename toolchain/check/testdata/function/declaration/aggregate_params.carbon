// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/declaration/aggregate_params.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/declaration/aggregate_params.carbon

// --- redeclared.carbon

library "[[@TEST_NAME]]";

fn Struct({.a = a: i32, .b = {c: i32, .d = (d: i32, e: i32)}}) -> i32;
fn Struct({.a = a: i32, .b = {c: i32, .d = (d: i32, e: i32)}}) -> i32 {
  return a + c + d + e;
}

fn Tuple((a: i32, ref b: i32), var (c: i32, d: i32), ()) -> i32;
fn Tuple((a: i32, ref b: i32), var (c: i32, d: i32), ()) -> i32 {
  b = a;
  return c + d;
}

fn Generic[T: type]({.a = unused a: T}, (unused b: T,)) {}

fn Default({.a = a: i32} = {.a = 1}) -> i32;
fn Default({.a = a: i32} = {.a = 1}) -> i32 { return a; }

// `unused` can differ.
fn Unused({.a = a: i32, .b = (b: i32, c: i32)});
fn Unused({.a = unused a: i32, .b = (unused b: i32, unused c: i32)}) {}

// --- import.carbon

library "[[@TEST_NAME]]";

import library "redeclared";

fn Call(p: i32*) -> i32 {
  Generic({.a = 1 as i32}, (2 as i32,));
  Unused({.a = 1, .b = (2, 3)});
  return Struct({.a = 1, .b = {.c = 2, .d = (3, 4)}}) +
         Tuple((1, ref *p), (2, 3), ()) + Default();
}

// --- fail_differs.carbon

library "[[@TEST_NAME]]";

fn FieldName({.a = a: i32});
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+14]]:14
// CHECK:STDERR:        │ fn FieldName({.a = a: i32});
// CHECK:STDERR:        ·              ──────┬──────
// CHECK:STDERR:        ·                    ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                       │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn FieldName({.b = unused a: i32}) {}
// CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: type `<pattern for {.b: i32}>` of parameter 1 in
// CHECK:STDERR:        ·                 ┃        redeclaration differs from previous parameter type
// CHECK:STDERR:        ·                 ┃        `<pattern for {.a: i32}>`
// CHECK:STDERR:        ·                 ┃        [RedeclParamDiffersType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn FieldName({.b = unused a: i32}) {}

fn FieldOrder({.a = a: i32, .b = b: i32});
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+14]]:15
// CHECK:STDERR:        │ fn FieldOrder({.a = a: i32, .b = b: i32});
// CHECK:STDERR:        ·               ──────────┬───────────────
// CHECK:STDERR:        ·                         ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                            │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn FieldOrder({.b = unused b: i32, .a = unused a: i32}) {}
// CHECK:STDERR:        ·               ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·               ┗━━┫ error: type `<pattern for {.b: i32, .a: i32}>` of parameter 1
// CHECK:STDERR:        ·                  ┃        in redeclaration differs from previous parameter type
// CHECK:STDERR:        ·                  ┃        `<pattern for {.a: i32, .b: i32}>`
// CHECK:STDERR:        ·                  ┃        [RedeclParamDiffersType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn FieldOrder({.b = unused b: i32, .a = unused a: i32}) {}

fn BindingName({.a = a: i32}, (b: i32, c: i32));
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+14]]:38
// CHECK:STDERR:        │ fn BindingName({.a = a: i32}, (b: i32, c: i32));
// CHECK:STDERR:        ·                               ┬───────────────
// CHECK:STDERR:        ·                               ╰──┤ previous declaration's corresponding
// CHECK:STDERR:        ·                                  │ parameter here
// CHECK:STDERR:        ·                                  │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn BindingName({.a = unused a: i32}, (unused b: i32, unused d: i32)) {}
// CHECK:STDERR:        ·                                      ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: redeclaration differs at
// CHECK:STDERR:        ·                                         ┃        parameter 2
// CHECK:STDERR:        ·                                         ┃        [RedeclParamDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn BindingName({.a = unused a: i32}, (unused b: i32, unused d: i32)) {}

fn ElementCount((a: i32, b: i32));
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+14]]:17
// CHECK:STDERR:        │ fn ElementCount((a: i32, b: i32));
// CHECK:STDERR:        ·                 ────────┬───────
// CHECK:STDERR:        ·                         ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                            │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ElementCount((unused a: i32, unused b: i32, unused c: i32)) {}
// CHECK:STDERR:        ·                 ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: type `<pattern for (i32, i32, i32)>` of parameter 1
// CHECK:STDERR:        ·                    ┃        in redeclaration differs from previous parameter
// CHECK:STDERR:        ·                    ┃        type `<pattern for (i32, i32)>`
// CHECK:STDERR:        ·                    ┃        [RedeclParamDiffersType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ElementCount((unused a: i32, unused b: i32, unused c: i32)) {}

fn ElementType({.a = (a: i32, b: i32)});
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+14]]:16
// CHECK:STDERR:        │ fn ElementType({.a = (a: i32, b: i32)});
// CHECK:STDERR:        ·                ─────────┬─────────────
// CHECK:STDERR:        ·                         ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                            │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ElementType({.a = (unused a: i32, unused b: bool)}) {}
// CHECK:STDERR:        ·                ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                ┗━━┫ error: type `<pattern for {.a: (i32, bool)}>` of parameter 1
// CHECK:STDERR:        ·                   ┃        in redeclaration differs from previous parameter type
// CHECK:STDERR:        ·                   ┃        `<pattern for {.a: (i32, i32)}>`
// CHECK:STDERR:        ·                   ┃        [RedeclParamDiffersType]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ElementType({.a = (unused a: i32, unused b: bool)}) {}

fn ElementForm({.a = a: i32});
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+12]]:16
// CHECK:STDERR:        │ fn ElementForm({.a = a: i32});
// CHECK:STDERR:        ·                ──────┬──────
// CHECK:STDERR:        ·                      ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                         │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn ElementForm({.a = var unused a: i32}) {}
// CHECK:STDERR:        ·                ━━━━━━━━━━━━┳━━━━━━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: redeclaration differs at parameter 1
// CHECK:STDERR:        ·                               ┃        [RedeclParamDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn ElementForm({.a = var unused a: i32}) {}

fn Shorthand({a: i32});
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+12]]:15
// CHECK:STDERR:        │ fn Shorthand({a: i32});
// CHECK:STDERR:        ·                ┬
// CHECK:STDERR:        ·                ╰──┤ comparing with previous declaration here
// CHECK:STDERR:        ·                   │ [RedeclParamSyntaxPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Shorthand({.a = unused a: i32}) {}
// CHECK:STDERR:        ·               ━┳
// CHECK:STDERR:        ·                ┗━━┫ error: redeclaration syntax differs here
// CHECK:STDERR:        ·                   ┃        [RedeclParamSyntaxDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Shorthand({.a = unused a: i32}) {}

fn StructOrTuple({.a = a: i32});
// CHECK:STDERR:        ╭─┤ fail_differs.carbon:[[@LINE+12]]:18
// CHECK:STDERR:        │ fn StructOrTuple({.a = a: i32});
// CHECK:STDERR:        ·                  ──────┬──────
// CHECK:STDERR:        ·                        ╰──┤ previous declaration's corresponding parameter here
// CHECK:STDERR:        ·                           │ [RedeclParamPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn StructOrTuple((unused a: i32,)) {}
// CHECK:STDERR:        ·                  ━━━━━━━━┳━━━━━━━
// CHECK:STDERR:        ·                          ┗━━┫ error: redeclaration differs at parameter 1
// CHECK:STDERR:        ·                             ┃        [RedeclParamDiffers]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn StructOrTuple((unused a: i32,)) {}

// --- fail_missing_default.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_missing_default.carbon:[[@LINE+14]]:46
// CHECK:STDERR: ->     │ fn InStruct({.a = (unused a: i32 = 1, unused b: i32)}) {}
// CHECK:STDERR:        ·                           ───┬──             ┳━━━━━
// CHECK:STDERR:        ·                              │               ┗━━┫ error: this pattern is missing
// CHECK:STDERR:        ·                              │                  ┃        a required default
// CHECK:STDERR:        ·                              │                  ┃        value
// CHECK:STDERR:        ·                              │                  ┃        [RequiredPatternDefaultValueMissing]
// CHECK:STDERR:        ·                              ╰────────────────────┤ all patterns to the right of
// CHECK:STDERR:        ·                                                   │ this first pattern with a
// CHECK:STDERR:        ·                                                   │ default value must also
// CHECK:STDERR:        ·                                                   │ specify a default value
// CHECK:STDERR:        ·                                                   │ [RequiredPatternDefaultValueFirstDefault]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn InStruct({.a = (unused a: i32 = 1, unused b: i32)}) {}

// CHECK:STDERR:        ╭─┤ fail_missing_default.carbon:[[@LINE+13]]:41
// CHECK:STDERR: ->     │ fn InVar(var (unused a: i32 = 1, unused b: i32)) {}
// CHECK:STDERR:        ·                      ───┬──             ┳━━━━━
// CHECK:STDERR:        ·                         │               ┗━━┫ error: this pattern is missing a
// CHECK:STDERR:        ·                         │                  ┃        required default value
// CHECK:STDERR:        ·                         │                  ┃        [RequiredPatternDefaultValueMissing]
// CHECK:STDERR:        ·                         ╰────────────────────┤ all patterns to the right of this
// CHECK:STDERR:        ·                                              │ first pattern with a default
// CHECK:STDERR:        ·                                              │ value must also specify a default
// CHECK:STDERR:        ·                                              │ value
// CHECK:STDERR:        ·                                              │ [RequiredPatternDefaultValueFirstDefault]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn InVar(var (unused a: i32 = 1, unused b: i32)) {}

// CHECK:STDERR:        ╭─┤ fail_missing_default.carbon:[[@LINE+24]]:61
// CHECK:STDERR: ->     │ fn InVarInStruct(var {.a = {.b = (unused a: i32 = 1, unused b: i32)}}) {}
// CHECK:STDERR:        ·                                          ───┬──             ┳━━━━━
// CHECK:STDERR:        ·                                             │               ┗━━┫ error: this
// CHECK:STDERR:        ·                                             │                  ┃        pattern
// CHECK:STDERR:        ·                                             │                  ┃        is
// CHECK:STDERR:        ·                                             │                  ┃        missing
// CHECK:STDERR:        ·                                             │                  ┃        a
// CHECK:STDERR:        ·                                             │                  ┃        required
// CHECK:STDERR:        ·                                             │                  ┃        default
// CHECK:STDERR:        ·                                             │                  ┃        value
// CHECK:STDERR:        ·                                             │                  ┃        [RequiredPatternDefaultValueMissing]
// CHECK:STDERR:        ·                                             ╰────────────────────┤ all patterns
// CHECK:STDERR:        ·                                                                  │ to the right
// CHECK:STDERR:        ·                                                                  │ of this first
// CHECK:STDERR:        ·                                                                  │ pattern with
// CHECK:STDERR:        ·                                                                  │ a default
// CHECK:STDERR:        ·                                                                  │ value must
// CHECK:STDERR:        ·                                                                  │ also specify
// CHECK:STDERR:        ·                                                                  │ a default
// CHECK:STDERR:        ·                                                                  │ value
// CHECK:STDERR:        ·                                                                  │ [RequiredPatternDefaultValueFirstDefault]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn InVarInStruct(var {.a = {.b = (unused a: i32 = 1, unused b: i32)}}) {}

fn Valid({.a = (unused a: i32, unused b: i32 = 1), .b = unused c: i32}) {}

// --- fail_symbolic_call_in_type.carbon

library "[[@TEST_NAME]]";

eval fn First({.a = a: Core.IntLiteral, .b = (unused b: Core.IntLiteral,)},
              unused c: Core.IntLiteral) -> Core.IntLiteral {
  return a;
}

class WithInt(N: Core.IntLiteral) {}

// The error prints the arguments as they are written in the call.
fn F[N: Core.IntLiteral](x: WithInt(First({.a = N, .b = (2,)}, 3))) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_symbolic_call_in_type.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type
  // CHECK:STDERR:        ·             ┃        `WithInt(First({.a = N, .b = (2,)}, 3))` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- fail_unused_without_definition.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_unused_without_definition.carbon:[[@LINE+15]]:24
// CHECK:STDERR: ->     │ fn Struct({.a = unused a: i32, .b = {unused b: i32}});
// CHECK:STDERR:        ·                        ━━━┳━━
// CHECK:STDERR:        ·                           ┗━━┫ error: `unused` modifier without a definition
// CHECK:STDERR:        ·                              ┃        [UnusedModifierWithoutDefinition]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_unused_without_definition.carbon:[[@LINE+8]]:45
// CHECK:STDERR: ->     │ fn Struct({.a = unused a: i32, .b = {unused b: i32}});
// CHECK:STDERR:        ·                                             ┳━━━━━
// CHECK:STDERR:        ·                                             ┗━━┫ error: `unused` modifier
// CHECK:STDERR:        ·                                                ┃        without a definition
// CHECK:STDERR:        ·                                                ┃        [UnusedModifierWithoutDefinition]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Struct({.a = unused a: i32, .b = {unused b: i32}});
// CHECK:STDERR:        ╭─┤ fail_unused_without_definition.carbon:[[@LINE+7]]:18
// CHECK:STDERR: ->     │ fn Tuple((unused a: i32, b: i32));
// CHECK:STDERR:        ·                  ━━━┳━━
// CHECK:STDERR:        ·                     ┗━━┫ error: `unused` modifier without a definition
// CHECK:STDERR:        ·                        ┃        [UnusedModifierWithoutDefinition]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Tuple((unused a: i32, b: i32));
