// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "extent";

class Width { adapt {}; }

impl Width as Core.ImplicitAs(Core.IntLiteral) {
  eval fn Convert(unused self) -> Core.IntLiteral { return 2; }
}
