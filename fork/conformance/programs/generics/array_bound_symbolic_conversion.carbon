// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 42
//
// The final impl permits the checker to use the same compile-time conversion
// for every Width(T), even while T is symbolic.

class Width(T: type) { adapt {}; }

final impl forall [T: type] Width(T) as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return 2; }
}

fn Add(generic T: type, pair: array(i32, {} as Width(T))) -> i32 {
  return pair[0] + pair[1];
}

fn Run() -> i32 { return Add(i32, (10, 7)) + Add(i64, (12, 13)); }
