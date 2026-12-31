// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "set";

import library "shapes";

fn SetShape(p: Shape*, n: i32) { *p = {.n = n, .k = 7}; }
fn SetBox[T: type](b: Box(T)*, n: i32) { *b = {.n = n, .p = b->p}; }
