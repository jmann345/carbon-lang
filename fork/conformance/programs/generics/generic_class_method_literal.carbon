// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL a method call on an instance of a generic class deduces the class's parameter again from the argument
// EXPECT-EXIT: 42
//
// In `Table(i32)`, the parameter `key: K` is an `i32`, and an integer literal
// converts to it: only implicit arguments are deduced from the arguments of a
// call (docs/design/functions.md, "Direct calls").

interface Hashable { fn Hash(self) -> i32; }

impl i32 as Hashable {
  fn Hash(self) -> i32 { return self + 2; }
}

class Table(K: Hashable) {
  fn HashOf(key: K) -> i32 { return key.Hash(); }
}

fn Run() -> i32 { return Table(i32).HashOf(40); }
