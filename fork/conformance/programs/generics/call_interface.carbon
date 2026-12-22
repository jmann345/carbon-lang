// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL `Core.Call` does not exist
// EXPECT-EXIT: 42
//
// A checked generic function takes a function and calls it: the type of the
// parameter is constrained by the `Call` interface, which every function type
// implements (docs/design/functions.md, "Indirect calls and the `Call`
// interface").

fn Twice[F: Core.Call(i32) where .Result = i32](f: F, x: i32) -> i32 {
  return f(f(x));
}

fn AddSix(n: i32) -> i32 { return n + 6; }

fn Run() -> i32 { return Twice(AddSix, 30); }
