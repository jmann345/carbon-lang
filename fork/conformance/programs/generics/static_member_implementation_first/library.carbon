// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "g";

fn Seven() -> i32 { return 7; }
var seed: i32 = Seven();

class G(T: type) { static var n: i32 = seed; }

fn Touch() -> i32;
