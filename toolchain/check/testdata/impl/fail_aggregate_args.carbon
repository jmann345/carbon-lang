// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/fail_aggregate_args.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/fail_aggregate_args.carbon

// Each call replaces a call of a thunk, and has a wrong argument for a tuple or
// struct pattern. It gives the error for the argument, and no other one.

// --- fail_struct.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F(self, {.a = a: i32, .b = b: i32}, c: i32) -> i32;
}

class C {}

impl C as I {
  fn F(unused self, {.a = a: i32, .b = unused b: i64}, unused c: i32) -> i32 {
    return a;
  }
}

fn FieldType(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_struct.carbon:[[@LINE+13]]:11
  // CHECK:STDERR:        │   fn F(self, {.a = a: i32, .b = b: i32}, c: i32) -> i32;
  // CHECK:STDERR:        ·              ─────────────┬────────────
  // CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)({.a = 1, .b = true}, 3);
  // CHECK:STDERR:        ·           ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot implicitly convert expression of type `bool` to
  // CHECK:STDERR:        ·              ┃        `i32`
  // CHECK:STDERR:        ·              ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)({.a = 1, .b = true}, 3);
}

fn MissingField(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_struct.carbon:[[@LINE+12]]:11
  // CHECK:STDERR:        │   fn F(self, {.a = a: i32, .b = b: i32}, c: i32) -> i32;
  // CHECK:STDERR:        ·              ─────────────┬────────────
  // CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)({.a = 1}, 3);
  // CHECK:STDERR:        ·           ━━━━┳━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: missing value for field `b` in struct initialization
  // CHECK:STDERR:        ·                  ┃        [StructInitMissingFieldInLiteral]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)({.a = 1}, 3);
}

fn ExtraField(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_struct.carbon:[[@LINE+21]]:11
  // CHECK:STDERR:        │   fn F(self, {.a = a: i32, .b = b: i32}, c: i32) -> i32;
  // CHECK:STDERR:        ·              ─────────────┬────────────
  // CHECK:STDERR:        ·                           ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                              │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)({.a = 1, .b = 2, .c = 3}, 3);
  // CHECK:STDERR:        ·           ━━━━━━━━┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: struct `{.a: i32, .b: i32}` has no field named `c`
  // CHECK:STDERR:        ·                      ┃        [StructInitUnexpectedFieldInLiteral]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_struct.carbon:[[@LINE-57]]:14
  // CHECK:STDERR: ->     │   fn F(self, {.a = a: i32, .b = b: i32}, c: i32) -> i32;
  // CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·              │  ┃        `Core.IntLiteral` to `{.a: i32, .b: i32}`
  // CHECK:STDERR:        ·              │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·              ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)({.a = 1, .b = 2, .c = 3}, 3);
}

fn NoStruct(c: C) {
  c.(I.F)(5, 3);
}

// --- fail_tuple.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F(self, (a: i32, b: i32), c: i32) -> i32;
}

class C {}

impl C as I {
  fn F(unused self, (a: i32, unused b: i64), unused c: i32) -> i32 {
    return a;
  }
}

fn ElementType(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_tuple.carbon:[[@LINE+40]]:15
  // CHECK:STDERR:        │   fn F(self, (a: i32, b: i32), c: i32) -> i32;
  // CHECK:STDERR:        ·              ────────┬───────
  // CHECK:STDERR:        ·                      ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                         │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)((1, true), 3);
  // CHECK:STDERR:        ·               ┳━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: cannot implicitly convert expression of type `bool` to
  // CHECK:STDERR:        ·                  ┃        `i32`
  // CHECK:STDERR:        ·                  ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_tuple.carbon:[[@LINE-25]]:14
  // CHECK:STDERR: ->     │   fn F(self, (a: i32, b: i32), c: i32) -> i32;
  // CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has
  // CHECK:STDERR:        ·              │  ┃        1
  // CHECK:STDERR:        ·              │  ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ·              ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_tuple.carbon:[[@LINE-34]]:14
  // CHECK:STDERR: ->     │   fn F(self, (a: i32, b: i32), c: i32) -> i32;
  // CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has
  // CHECK:STDERR:        ·              │  ┃        3
  // CHECK:STDERR:        ·              │  ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ·              ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_tuple.carbon:[[@LINE-43]]:14
  // CHECK:STDERR: ->     │   fn F(self, (a: i32, b: i32), c: i32) -> i32;
  // CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·              │  ┃        `Core.IntLiteral` to `(i32, i32)`
  // CHECK:STDERR:        ·              │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·              ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)((1, true), 3);
}

fn TooFew(c: C) {
  c.(I.F)((1,), 3);
}

fn TooMany(c: C) {
  c.(I.F)((1, 2, 3), 3);
}

fn NoTuple(c: C) {
  c.(I.F)(5, 3);
}

// --- fail_nested.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F(self, (a: i32, {.b = (b: i32, c: i32)}), d: i32) -> i32;
}

class C {}

impl C as I {
  fn F(unused self, (unused a: i32, {.b = (unused b: i64, unused c: i32)}),
       d: i32) -> i32 {
    return d;
  }
}

fn InnerType(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_nested.carbon:[[@LINE+13]]:21
  // CHECK:STDERR:        │   fn F(self, (a: i32, {.b = (b: i32, c: i32)}), d: i32) -> i32;
  // CHECK:STDERR:        ·              ────────────────┬────────────────
  // CHECK:STDERR:        ·                              ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)((1, {.b = (2, true)}), 4);
  // CHECK:STDERR:        ·                     ┳━━━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                        ┃        `bool` to `i32`
  // CHECK:STDERR:        ·                        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)((1, {.b = (2, true)}), 4);
}

fn InnerCount(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_nested.carbon:[[@LINE+13]]:21
  // CHECK:STDERR:        │   fn F(self, (a: i32, {.b = (b: i32, c: i32)}), d: i32) -> i32;
  // CHECK:STDERR:        ·              ────────────────┬────────────────
  // CHECK:STDERR:        ·                              ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)((1, {.b = (2, 3, 4)}), 4);
  // CHECK:STDERR:        ·                     ┳━━━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: cannot initialize tuple of 2 elements from tuple
  // CHECK:STDERR:        ·                        ┃        with 3 elements
  // CHECK:STDERR:        ·                        ┃        [TupleInitElementCountMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)((1, {.b = (2, 3, 4)}), 4);
}

fn InnerField(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_nested.carbon:[[@LINE+12]]:15
  // CHECK:STDERR:        │   fn F(self, (a: i32, {.b = (b: i32, c: i32)}), d: i32) -> i32;
  // CHECK:STDERR:        ·              ────────────────┬────────────────
  // CHECK:STDERR:        ·                              ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                 │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.(I.F)((1, {.c = (2, 3)}), 4);
  // CHECK:STDERR:        ·               ━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: struct `{.b: (i32, i32)}` has no field named `c`
  // CHECK:STDERR:        ·                        ┃        [StructInitUnexpectedFieldInLiteral]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)((1, {.c = (2, 3)}), 4);
}

// --- fail_nested_tuple.carbon

library "[[@TEST_NAME]]";

interface I {
  fn F(self, var ((a: i32, b: i32), c: i32), d: i32) -> i32;
  fn G(self, ((a: i32, b: i32), c: i32), d: i32) -> i32;
}

class C {}

impl C as I {
  fn F(unused self, ((unused a: i32, unused b: i64), unused c: i32), d: i32)
      -> i32 {
    return d;
  }
  fn G(unused self, ((unused a: i32, unused b: i64), unused c: i32), d: i32)
      -> i32 {
    return d;
  }
}

fn Outer(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_nested_tuple.carbon:[[@LINE+12]]:11
  // CHECK:STDERR: ->     │   c.(I.F)((1, 2, 3), 4);
  // CHECK:STDERR:        ·           ┳━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot initialize tuple of 2 elements from tuple with 3
  // CHECK:STDERR:        ·           │  ┃        elements
  // CHECK:STDERR:        ·           │  ┃        [TupleInitElementCountMismatch]
  // CHECK:STDERR:        ·           ╰────┤ argument passed here [InCallArgForVarParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_nested_tuple.carbon
  // CHECK:STDERR:        · ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)((1, 2, 3), 4);
}

fn Inner(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_nested_tuple.carbon:[[@LINE+21]]:12
  // CHECK:STDERR: ->     │   c.(I.F)(((1, 2, 3), 4), 5);
  // CHECK:STDERR:        ·           ─┳━━━━━━━━────
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot initialize tuple of 2 elements from tuple with 3
  // CHECK:STDERR:        ·            │  ┃        elements
  // CHECK:STDERR:        ·            │  ┃        [TupleInitElementCountMismatch]
  // CHECK:STDERR:        ·            ╰────┤ argument passed here [InCallArgForVarParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_nested_tuple.carbon
  // CHECK:STDERR:        · ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_nested_tuple.carbon:[[@LINE-45]]:15
  // CHECK:STDERR: ->     │   fn G(self, ((a: i32, b: i32), c: i32), d: i32) -> i32;
  // CHECK:STDERR:        ·              ─┳━━━━━━━━━━━━━━━─────────
  // CHECK:STDERR:        ·               ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal
  // CHECK:STDERR:        ·               │  ┃        has 3
  // CHECK:STDERR:        ·               │  ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ·               ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)(((1, 2, 3), 4), 5);
}

fn InnerWithoutVar(c: C) {
  c.(I.G)(((1, 2, 3), 4), 5);
}

// --- interface.carbon

library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╷ ╭── imported from: fail_imported_interface.carbon [InImport]
  // CHECK:STDERR:        ├─┤ interface.carbon:[[@LINE+9]]:14
  // CHECK:STDERR: ->     │   fn F(self, (a: i32, {.b = b: i32})) -> i32;
  // CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has
  // CHECK:STDERR:        ·              │  ┃        3
  // CHECK:STDERR:        ·              │  ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ·              ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(self, (a: i32, {.b = b: i32})) -> i32;
  fn G(self, var (a: i32, b: i32), c: i32) -> i32;
  // CHECK:STDERR:        ╷ ╭── imported from: fail_imported_interface.carbon [InImport]
  // CHECK:STDERR:        ├─┤ interface.carbon:[[@LINE+9]]:14
  // CHECK:STDERR: ->     │   fn H(self, ((a: i32, b: i32), c: i32), d: i32) -> i32;
  // CHECK:STDERR:        ·              ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has
  // CHECK:STDERR:        ·              │  ┃        3
  // CHECK:STDERR:        ·              │  ┃        [TuplePatternSizeDoesntMatchLiteral]
  // CHECK:STDERR:        ·              ╰────┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn H(self, ((a: i32, b: i32), c: i32), d: i32) -> i32;
}

// --- fail_imported_interface.carbon

library "[[@TEST_NAME]]";

import library "interface";

class C {}

impl C as I {
  fn F(unused self, (unused a: i32, {.b = unused b: i64})) -> i32 { return 0; }
  fn G(unused self, (unused a: i32, unused b: i64), c: i32) -> i32 { return c; }
  fn H(unused self, ((unused a: i32, unused b: i64), unused c: i32), d: i32)
      -> i32 {
    return d;
  }
}

fn Outer(c: C) {
  c.(I.F)((1, {.b = 2}, 3));
}

fn Inner(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_imported_interface.carbon:[[@LINE+13]]:15
  // CHECK:STDERR: ->     │   c.(I.F)((1, {.c = 2}));
  // CHECK:STDERR:        ·               ━━━━┳━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: struct `{.b: i32}` has no field named `c`
  // CHECK:STDERR:        ·                      ┃        [StructInitUnexpectedFieldInLiteral]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ interface.carbon
  // CHECK:STDERR:        │   fn F(self, (a: i32, {.b = b: i32})) -> i32;
  // CHECK:STDERR:        ·              ───────────┬───────────
  // CHECK:STDERR:        ·                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.F)((1, {.c = 2}));
}

fn Var(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_imported_interface.carbon:[[@LINE+12]]:11
  // CHECK:STDERR: ->     │   c.(I.G)((1, 2, 3), 4);
  // CHECK:STDERR:        ·           ┳━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot initialize tuple of 2 elements from tuple with 3
  // CHECK:STDERR:        ·           │  ┃        elements
  // CHECK:STDERR:        ·           │  ┃        [TupleInitElementCountMismatch]
  // CHECK:STDERR:        ·           ╰────┤ argument passed here [InCallArgForVarParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_imported_interface.carbon
  // CHECK:STDERR:        · ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.(I.G)((1, 2, 3), 4);
}

// The elements of the pattern have no location here, so the error is at the
// whole pattern.
fn InnerTuple(c: C) {
  c.(I.H)(((1, 2, 3), 4), 5);
}
