// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL a pointer inside a generic link trips the recursion check on the enclosing class
// EXPECT-EXIT: 42

class Link(T: type) { var value: T*; }
class Node { var next: Link(Node); }

fn Test(unused generic T: Core.Destroy) -> i32 { return 42; }
fn Run() -> i32 { return Test(Node); }
