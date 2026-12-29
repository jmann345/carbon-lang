// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/imported_error_binding.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/imported_error_binding.carbon

// --- fail_message.carbon
library "message";

// The invalid alternative is diagnosed here. Its name still resolves in
// clients so that the compiler can continue checking other arms.
class Key { var id: i32; }

choice Slot(T: Core.Copy & Core.Destroy) {
  Empty,
  // CHECK:STDERR:        ╭─┤ fail_message.carbon:[[@LINE+9]]:7
  // CHECK:STDERR: ->     │   Full(key: Key, item: T)
  // CHECK:STDERR:        ·       ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `generic choice alternative payload that is not trivially copyable and destructible`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Full(key: Key, item: T)
}

// --- use.carbon
library "use";

import library "message";

// Both names in the failed pattern are used. The client has no errors of its
// own, so its SemIR still needs a definition for each binding.
fn Consume(unused v: i32) {}
fn Read(s: Slot(i32)) {
  match (s) {
    case .Empty => { Consume(0); }
    case .Full(key: Key, n: i32) => { Consume(key.id); Consume(n); }
  }
}
