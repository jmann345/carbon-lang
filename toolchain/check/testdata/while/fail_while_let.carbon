// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/while/fail_while_let.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/while/fail_while_let.carbon

// while-let negatives (W-012): the bindings end with the loop, an
// irrefutable pattern warns, and `and`/`or` chaining is reserved.

// --- fail_binding_after_loop.carbon
library "[[@TEST_NAME]]";

choice OptInt {
  Some(x: i32),
  None
}
fn Next(n: i32) -> OptInt {
  if (n > 0) {
    return OptInt.Some(n - 1);
  }
  return OptInt.None;
}

// CHECK:STDERR:        ╭─┤ fail_binding_after_loop.carbon:[[@LINE+6]]:8
// CHECK:STDERR: ->     │ fn Use(n: i32) {}
// CHECK:STDERR:        ·        ━━━┳━━
// CHECK:STDERR:        ·           ┗━━┫ warning: binding `n` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(n: i32) {}

fn F(start: i32) {
  var cur: i32 = start;
  while (let .Some(x: i32) = Next(cur)) {
    cur = x;
  }
  // CHECK:STDERR:        ╭─┤ fail_binding_after_loop.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   Use(x);
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: name `x` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Use(x);
}

// --- irrefutable.carbon
library "[[@TEST_NAME]]";

fn F(start: i32) -> i32 {
  var cur: i32 = start;
  // CHECK:STDERR:        ╭─┤ irrefutable.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   while (let n: i32 = cur) {
  // CHECK:STDERR:        ·          ━┳━
  // CHECK:STDERR:        ·           ┗━━┫ warning: pattern always matches, so this binding cannot fail
  // CHECK:STDERR:        ·              ┃          [IrrefutablePatternAlwaysMatches]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  while (let n: i32 = cur) {
    cur = n - 1;
    if (cur < 0) {
      break;
    }
  }
  return cur;
}

// --- fail_chain_reserved.carbon
library "[[@TEST_NAME]]";

fn F(a: bool, b: bool) {
  // CHECK:STDERR:        ╭─┤ fail_chain_reserved.carbon:[[@LINE+9]]:21
  // CHECK:STDERR: ->     │   while (let true = a and b) {
  // CHECK:STDERR:        ·                     ┳━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: `and`/`or` at the top level of a pattern
  // CHECK:STDERR:        ·                        ┃        condition's initializer is reserved for pattern
  // CHECK:STDERR:        ·                        ┃        chaining; parenthesize the expression
  // CHECK:STDERR:        ·                        ┃        [PatternConditionChainReserved]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  while (let true = a and b) {
    break;
  }
}
