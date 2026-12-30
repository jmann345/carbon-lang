// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "mid";

import library "lib";

fn MakeLength(n: i32) -> Length { return {.n = n}; }
fn MakeBox(n: i32) -> Box(i32) { return {.value = n}; }
fn SizeInMid(x: Length) -> i32 { return SizeOf(x); }
