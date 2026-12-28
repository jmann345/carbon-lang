// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

private var pair: (i32, i32) = (10, 11);
let ref second: i32 = pair.1;
fn ReadSecond() -> i32 { return pair.1; }
