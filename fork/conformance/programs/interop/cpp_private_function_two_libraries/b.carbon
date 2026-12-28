// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import library "pair";

private fn F() -> i32 { return 2; }
private fn Sum(p: Pair) -> i32 { return p.x + p.y + 2; }
private fn Generic[T: Core.Copy](unused value: T) -> i32 { return 2; }

alias F_b = F;
alias Sum_b = Sum;
alias Generic_b = Generic;
