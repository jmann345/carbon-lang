// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 42
//
// The final impl converts each Width(N) to N. The two calls require
// different lengths for the array parameter.

class Width(N: Core.IntLiteral) { adapt {}; }

final impl forall [N: Core.IntLiteral]
    Width(N) as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return N; }
}

fn Add(generic N: Core.IntLiteral,
       values: array(i32, {} as Width(N))) -> i32 {
  return values[0] + values[1];
}

fn Run() -> i32 { return Add(2, (8, 9)) + Add(3, (12, 13, 14)); }
