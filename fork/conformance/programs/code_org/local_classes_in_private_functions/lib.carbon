// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

base class P { virtual fn V(unused self) -> i32 { return 1; } }
base class Q { virtual fn V(unused self) -> i32 { return 2; } }
fn CallP(p: P*) -> i32 { return p->V(); }
fn CallQ(q: Q*) -> i32 { return q->V(); }

fn FromGeneric1() -> i32;
fn FromGeneric2() -> i32;
fn FromMusteval1() -> i32;
fn FromMusteval2() -> i32;
