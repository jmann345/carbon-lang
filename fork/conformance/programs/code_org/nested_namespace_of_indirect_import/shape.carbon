// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";
import library "owner";
class Shape { var owner: NS.Inner.Owner; }
fn Make(n: i32) -> Shape { return {.owner = {.n = n}}; }
fn Twice(s: Shape) -> i32 { return NS.Inner.Get(s.owner); }
fn Boxed(n: i32) -> NS.Box(i32) { return {.t = n}; }
