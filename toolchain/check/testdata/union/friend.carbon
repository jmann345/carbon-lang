// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/friend.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/friend.carbon

// Fork (UN-1, UA-3): `friend` in a union body (upstream 5fed32a9a) follows the
// class rules (docs/design/unions.md, "Union members"; fork/unions/plan.md
// item 9): the union's friend scopes are collected as a class's are, so the
// `friend` handler's `AppendToTop` has an array to append to
// (fork/upstream/ua3-plan.md §0.4 item 23, review fold A-M1).

// --- friend_class.carbon
library "[[@TEST_NAME]]";

class Friend;

union U {
  private var word: i32;
  var other: i32;
  friend Friend;
}

class Friend {
  fn F(u: U) -> i32 {
    return u.word;
  }
}

// --- fail_non_friend.carbon
library "[[@TEST_NAME]]";

union U {
  private var word: i32;
  var other: i32;
}

fn F(u: U) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_non_friend.carbon:[[@LINE+11]]:10
  // CHECK:STDERR:        │   private var word: i32;
  // CHECK:STDERR:        ·               ──┬─
  // CHECK:STDERR:        ·                 ╰──┤ declared here [ClassMemberDeclaration]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return u.word;
  // CHECK:STDERR:        ·          ━━━┳━━
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot access private member `word` of type `U`
  // CHECK:STDERR:        ·                ┃        [ClassInvalidMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return u.word;
}

// --- init_private_field_in_union.carbon
library "[[@TEST_NAME]]";

union U {
  private var word: i32;
  var other: i32;

  fn Make() -> U { return {.word = 1}; }
}

fn F() {
  var unused u: U = {.other = 1};
}

// --- fail_init_private_field.carbon
library "[[@TEST_NAME]]";

union U {
  private var word: i32;
  var other: i32;
}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_init_private_field.carbon:[[@LINE+11]]:21
  // CHECK:STDERR:        │   private var word: i32;
  // CHECK:STDERR:        ·               ──┬─
  // CHECK:STDERR:        ·                 ╰──┤ declared here [ClassMemberDeclaration]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused u: U = {.word = 1};
  // CHECK:STDERR:        ·                     ━┳━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: cannot access private member `word` of type `U`
  // CHECK:STDERR:        ·                         ┃        [ClassInvalidMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused u: U = {.word = 1};
}

// --- fail_friend_var.carbon
library "[[@TEST_NAME]]";

var v: i32;

union U {
  private var word: i32;
  // CHECK:STDERR:        ╭─┤ fail_friend_var.carbon:[[@LINE+7]]:10
  // CHECK:STDERR: ->     │   friend v;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: friend declaration names entity that is not a name scope
  // CHECK:STDERR:        ·             ┃        [FriendNotNameScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  friend v;
}
