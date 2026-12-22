// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// KNOWN-FAIL: COMPILE-FAIL `...and` and `...or` are not implemented
// EXPECT-EXIT: 101
//
// `...and` and `...or` combine a condition on every argument with `and` or `or`
// (docs/design/variadics.md, "Overview").

fn AllPositive(... each n: i32) -> bool { return ...and each n > 0; }

fn AnyPositive(... each n: i32) -> bool { return ...or each n > 0; }

fn Run() -> i32 {
  return (if AllPositive(4, 5, 6) then 100 else 0) +
         (if AllPositive(4, -5, 6) then 10 else 0) +
         (if AnyPositive(4, -5, 6) then 1 else 0);
}
