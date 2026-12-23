// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

class Counter {
  var n: i32;
}

fn FieldOf(generic N: i32) -> i32 { return ({.n = N} as Counter).n; }
