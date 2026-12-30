// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "k";
import library "h";
fn Read() -> i32 { return G(i32).n; }
class K(T: type) { static var n: i32 = Read(); }
fn Touch() -> i32;
