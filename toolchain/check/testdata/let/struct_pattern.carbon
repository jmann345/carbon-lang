// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/let/struct_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/let/struct_pattern.carbon

// The `let`/`var`/parameter lane of struct patterns is upstream's (c6b54b57e,
// taken at UA-3; W-077's slice boundary and W-079's residue until then): the
// initializer is converted to the pattern's own struct type. The four shapes
// W-077 pinned as the surviving `struct pattern start` TODO now check, two of
// them (a parameter list, a `let` inside a match ARM BODY whose innermost
// full-pattern is the `let`'s `NameBindingDecl` and not the arm's
// `MatchCaseArm`) pinned nowhere upstream. The `_` field is the match lane's
// only (W-077's discard walks the scrutinee's own type); in this lane it keeps
// upstream's TODO (W-079's remaining clause), pinned by the last split
// (fork/upstream/ua3-plan.md D-UA3-6, R-3; review folds A-M2, A-M4, B-M1).

// --- let.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ let.carbon:[[@LINE+6]]:8
  // CHECK:STDERR: ->     │   let {x: i32} = {.x = 1};
  // CHECK:STDERR:        ·        ━━━┳━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `x` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let {x: i32} = {.x = 1};
}

// --- var.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ var.carbon:[[@LINE+6]]:13
  // CHECK:STDERR: ->     │   var {.x = y: i32} = {.x = 1};
  // CHECK:STDERR:        ·             ━━━┳━━
  // CHECK:STDERR:        ·                ┗━━┫ warning: binding `y` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var {.x = y: i32} = {.x = 1};
}

// --- param.carbon
library "[[@TEST_NAME]]";

fn F({x: i32});

// --- let_in_match_arm_body.carbon
library "[[@TEST_NAME]]";

// The regression trap for any future gate re-siting: inside the arm's BODY
// the match lane's gate must not fire — the body's innermost full-pattern is
// the `let`'s `NameBindingDecl`, not the arm's `MatchCaseArm`.
fn F(x: i32) -> i32 {
  match (x) {
    case n: i32 => {
      let {y: i32} = {.y = n};
      return y;
    }
  }
  return -1;
}

// --- fail_todo_underscore_param.carbon
library "[[@TEST_NAME]]";

// Upstream's `Struct pattern underscore field` TODO outside the match lane
// (W-079): the parameter lane converts to the pattern's own type and reads no
// discard.
// CHECK:STDERR:        ╭─┤ fail_todo_underscore_param.carbon:[[@LINE+7]]:15
// CHECK:STDERR: ->     │ fn F({x: i32, _});
// CHECK:STDERR:        ·               ┳
// CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `Struct pattern underscore field`
// CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F({x: i32, _});
