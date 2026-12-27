// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 42
//
// A conversion from a const value forwards to the unqualified conversion
// when the prelude says so. A more specific impl takes precedence.

class PairSize { adapt {}; }
impl PairSize as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return 2; }
}

class Width { adapt i32; }
impl Width as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return 2; }
}
impl const Width as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return 3; }
}

fn Run() -> i32 {
  var a: array(i32, {} as const PairSize) = (1, 17);
  var b: array(i32, (7 as i32) as const Width) = (2, 3, 25);
  return a[1] + b[2];
}
