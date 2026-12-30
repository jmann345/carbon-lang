// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/fail_struct_pattern_argument_in_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/fail_struct_pattern_argument_in_type.carbon

// --- fail_struct_argument.carbon

library "[[@TEST_NAME]]";

eval fn First({.a = a: Core.IntLiteral, .b = (unused b: Core.IntLiteral,)},
              unused c: Core.IntLiteral) -> Core.IntLiteral {
  return a;
}

class WithInt(N: Core.IntLiteral) {}

// The error prints the arguments as they are written in the call.
fn F[N: Core.IntLiteral](x: WithInt(First({.a = N, .b = (2,)}, 3))) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_struct_argument.carbon:[[@LINE+14]]:10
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

// --- fail_arguments_around_struct.carbon

library "[[@TEST_NAME]]";

eval fn G(unused p: Core.IntLiteral,
          (unused q: Core.IntLiteral, {.b = unused b: Core.IntLiteral, .a = a: Core.IntLiteral}),
          unused r: Core.IntLiteral) -> Core.IntLiteral {
  return a;
}

class WithInt(N: Core.IntLiteral) {}

// Each argument is printed in its place.
fn F[N: Core.IntLiteral](x: WithInt(G(1, (2, {.b = 3, .a = N}), 4))) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_arguments_around_struct.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type
  // CHECK:STDERR:        ·             ┃        `WithInt(G(1, (2, {.b = 3, .a = N}), 4))` does not match
  // CHECK:STDERR:        ·             ┃        return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- fail_struct_pattern_with_error.carbon

library "[[@TEST_NAME]]";

eval fn G(y: Core.IntLiteral,
          // CHECK:STDERR:        ╭─┤ fail_struct_pattern_with_error.carbon:[[@LINE+7]]:59
          // CHECK:STDERR: ->     │           {.a = unused a: Core.IntLiteral, .b = unused b: Undefined},
          // CHECK:STDERR:        ·                                                           ━━━━┳━━━━
          // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
          // CHECK:STDERR:        · ┃ error: name `Undefined` not found [NameNotFound]
          // CHECK:STDERR:        ╰────
          // CHECK:STDERR:
          {.a = unused a: Core.IntLiteral, .b = unused b: Undefined},
          unused c: Core.IntLiteral) -> Core.IntLiteral {
  return y;
}

class WithInt(N: Core.IntLiteral) {}

fn F[N: Core.IntLiteral](x: WithInt(G(N, {.a = 7, .b = 4}, 5))) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_struct_pattern_with_error.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type `WithInt(G(N, <error>, 5))` does not
  // CHECK:STDERR:        ·             ┃        match return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- fail_nested_struct_argument.carbon

library "[[@TEST_NAME]]";

eval fn Second({.a = {}, .b = {.c = c: Core.IntLiteral, .d = unused d: bool}})
    -> Core.IntLiteral {
  return c;
}

class WithInt(N: Core.IntLiteral) {}

fn F[N: Core.IntLiteral](
    x: WithInt(Second({.a = {}, .b = {.c = N, .d = true}}))) -> auto {
  return ();
  // CHECK:STDERR:        ╭─┤ fail_nested_struct_argument.carbon:[[@LINE+14]]:10
  // CHECK:STDERR:        │   return ();
  // CHECK:STDERR:        ·          ─┬
  // CHECK:STDERR:        ·           ╰──┤ return type previously deduced as `()` here
  // CHECK:STDERR:        ·              │ [DeducedReturnTypeMismatchPrevious]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: deduced return type
  // CHECK:STDERR:        ·             ┃        `WithInt(Second({.a = {}, .b = {.c = N, .d = true}}))` does
  // CHECK:STDERR:        ·             ┃        not match return type deduced earlier
  // CHECK:STDERR:        ·             ┃        [DeducedReturnTypeMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}
