// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "k";
import library "h";
fn Seven() -> i32 { return 7; }
class K(T: type) { static var m: i32 = G(T).n + Seven(); }
