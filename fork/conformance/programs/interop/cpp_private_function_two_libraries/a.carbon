// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import library "pair";

private fn F() -> i32 { return 1; }
private fn Sum(p: Pair) -> i32 { return p.x + p.y + 1; }
private fn Generic[T: Core.Copy](unused value: T) -> i32 { return 1; }

alias F_a = F;
alias Sum_a = Sum;
alias Generic_a = Generic;
