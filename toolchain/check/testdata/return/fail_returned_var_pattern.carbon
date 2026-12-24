// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/fail_returned_var_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/fail_returned_var_pattern.carbon

// `return var` returns the whole declared object, so the variable cannot be a
// part of a pattern. Each of these patterns declares another object too.
//
// TODO: Reject a pattern with one binding too, such as `(v: i32,)`, if the
// declared object is not of the return type.

// --- fail_second_binding.carbon

library "[[@TEST_NAME]]";

fn Second() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_second_binding.carbon:[[@LINE+10]]:32
  // CHECK:STDERR: ->     │   returned var (v: i32, unused w: i32) = (0, 1);
  // CHECK:STDERR:        ·                 ───┬──         ┳━━━━━
  // CHECK:STDERR:        ·                    │           ┗━━┫ error: cannot declare a `returned var` in
  // CHECK:STDERR:        ·                    │              ┃        the scope of another `returned var`
  // CHECK:STDERR:        ·                    │              ┃        [ReturnedVarShadowed]
  // CHECK:STDERR:        ·                    ╰────────────────┤ `returned var` was declared here
  // CHECK:STDERR:        ·                                     │ [ReturnedVarHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var (v: i32, unused w: i32) = (0, 1);
  return var;
}

// --- fail_underscore.carbon

library "[[@TEST_NAME]]";

fn Underscore() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_underscore.carbon:[[@LINE+11]]:35
  // CHECK:STDERR: ->     │   returned var {.a = v: i32, .b = _: i32} = {.a = 0, .b = 1};
  // CHECK:STDERR:        ·                      ───┬──       ┳━━━━━
  // CHECK:STDERR:        ·                         │         ┗━━┫ error: cannot declare a `returned var` in
  // CHECK:STDERR:        ·                         │            ┃        the scope of another
  // CHECK:STDERR:        ·                         │            ┃        `returned var`
  // CHECK:STDERR:        ·                         │            ┃        [ReturnedVarShadowed]
  // CHECK:STDERR:        ·                         ╰──────────────┤ `returned var` was declared here
  // CHECK:STDERR:        ·                                        │ [ReturnedVarHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var {.a = v: i32, .b = _: i32} = {.a = 0, .b = 1};
  return var;
}

// --- fail_other_type.carbon

library "[[@TEST_NAME]]";

fn OtherType() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_other_type.carbon:[[@LINE+23]]:32
  // CHECK:STDERR:        │ fn OtherType() -> i32 {
  // CHECK:STDERR:        ·                   ─┬─
  // CHECK:STDERR:        ·                    ╰──┤ return type of function is `i32` [ReturnTypeHereNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   returned var ((v: i32,), (_: {},)) = ((0,), ({},));
  // CHECK:STDERR:        ·                                ┳━
  // CHECK:STDERR:        ·                                ┗━━┫ error: type `{}` of `returned var` does not
  // CHECK:STDERR:        ·                                   ┃        match return type of enclosing
  // CHECK:STDERR:        ·                                   ┃        function
  // CHECK:STDERR:        ·                                   ┃        [ReturnedVarWrongType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_other_type.carbon:[[@LINE+10]]:29
  // CHECK:STDERR: ->     │   returned var ((v: i32,), (_: {},)) = ((0,), ({},));
  // CHECK:STDERR:        ·                  ───┬──     ┳━━━━
  // CHECK:STDERR:        ·                     │       ┗━━┫ error: cannot declare a `returned var` in the
  // CHECK:STDERR:        ·                     │          ┃        scope of another `returned var`
  // CHECK:STDERR:        ·                     │          ┃        [ReturnedVarShadowed]
  // CHECK:STDERR:        ·                     ╰────────────┤ `returned var` was declared here
  // CHECK:STDERR:        ·                                  │ [ReturnedVarHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var ((v: i32,), (_: {},)) = ((0,), ({},));
  return var;
}

// --- fail_todo_other_fields.carbon

library "[[@TEST_NAME]]";

// This stays an error if the pattern is supported: `{.a: i32, .b: i32}` is not
// the return type.
fn OtherFields() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_other_fields.carbon:[[@LINE+8]]:30
  // CHECK:STDERR: ->     │   returned var {.a = v: i32, _} = {.a = 0, .b = 1};
  // CHECK:STDERR:        ·                              ┳
  // CHECK:STDERR:        ·                              ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·                                 ┃        `Struct pattern underscore field`
  // CHECK:STDERR:        ·                                 ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var {.a = v: i32, _} = {.a = 0, .b = 1};
  return var;
}
