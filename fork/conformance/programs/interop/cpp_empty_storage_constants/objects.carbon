// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "objects";

base class Tag {}
base class Stamp { extend base: Tag; }
class WithStamp { extend base: Stamp; var n: i32; }
class WithTag { extend base: Tag; var tag: Tag; var n: i32; }

let first: WithStamp = {.base = {.base = {}}, .n = 17};
let rows: array(WithTag, 2) = (
    {.base = {}, .tag = {}, .n = 23},
    {.base = {}, .tag = {}, .n = 29});

fn First() -> i32 { return first.n; }
fn At(i: i32) -> i32 { return rows[i].n; }

var item: WithTag = {.base = {}, .tag = {}, .n = 31};
fn Item() -> WithTag* { return &item; }
