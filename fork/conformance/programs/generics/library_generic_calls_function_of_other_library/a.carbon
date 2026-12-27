// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

class Param { var n: i32; }
class Result { var a: i32; var b: i32; var c: i32; }
class Maker { fn Make(p: Param) -> Result; }
fn Maker.Make(p: Param) -> Result { return {.a = p.n, .b = 1, .c = p.n * 2}; }
