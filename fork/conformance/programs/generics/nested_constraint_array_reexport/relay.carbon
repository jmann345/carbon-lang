// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "relay";

export import library "base";

alias Pair = array(i32, 2);

fn ReadPair(generic V: Outer(i32).Inner(Pair).HasKey) -> i32 {
  return V.(Key(i32, Pair).Id)();
}
