// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "relay";
import library "leaf";

fn CallF[T: Core.Copy](x: T, n: i32) -> T { return F(x, n); }
fn CallPlain(generic K: i32) -> i32 { return Plain(K); }
