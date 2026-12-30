// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "owner";

class Hidden { var n: i32; }

var first: Hidden = {.n = 17};
var second: Hidden = {.n = 29};

fn First() -> Hidden* { return &first; }
fn Second() -> Hidden* { return &second; }
fn Read(p: Hidden*) -> i32 { return p->n; }
