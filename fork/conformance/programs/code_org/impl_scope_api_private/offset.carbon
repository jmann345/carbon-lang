// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "offset";

private fn AddOffset(x: i32) -> i32;

fn FromApi(x: i32) -> i32 { return AddOffset(x); }
fn FromSibling(x: i32) -> i32;
