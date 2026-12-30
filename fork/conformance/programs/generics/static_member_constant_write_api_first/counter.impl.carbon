// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "counter";

fn Bump() -> i32 {
  let p: i32* = &Counter(i32).n;
  let old: i32 = *p;
  *p = old + 1;
  return old;
}

var old_impl: i32 = Bump();

fn OldSum() -> i32 { return old_api + old_impl; }
