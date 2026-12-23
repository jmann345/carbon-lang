// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "other";
import library "counter";

fn GetInOther() -> i32 { return Counter(i32).n; }
fn SetInOther(n: i32) { Counter(i64).n = n; }
