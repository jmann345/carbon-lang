// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

fn Bump() -> i32;
fn OldSum() -> i32;

var old_api: i32 = Bump();

class Counter(T: type) { static var n: i32 = 7; }

var after_api: i32 = Counter(i32).n;
