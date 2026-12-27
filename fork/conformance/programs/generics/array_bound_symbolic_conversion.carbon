// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the conversion of `Width(T)` by an `eval fn` is rejected as a nonconstant array bound when `T` is symbolic
// EXPECT-EXIT: 42

class Width(T: type) { adapt {}; }

impl forall [T: type] Width(T) as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return 2; }
}

fn Add(generic T: type, pair: array(i32, {} as Width(T))) -> i32 {
  return pair[0] + pair[1];
}

fn Run() -> i32 { return Add(i32, (10, 7)) + Add(i64, (12, 13)); }
