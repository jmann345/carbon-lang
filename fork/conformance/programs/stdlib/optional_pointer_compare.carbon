// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   1
//   0
//
// Pointer-niche `Core.Optional(i32*)` equality using the prelude's address
// equality impl (`T* as Core.EqWith(Self)`): two `Some` values holding the
// address of `n` are equal (1); `Some(&n)` and `Some(&m)` differ although `n`
// and `m` hold the same value (0); two empty values are equal (1); an empty
// value differs from `Some(&n)` (0).

import Core library "io";

fn B(b: bool) -> i32 { return if b then 1 else 0; }

fn Run() -> i32 {
  var n: i32 = 1;
  var m: i32 = 1;
  let some_n: Core.Optional(i32*) = Core.Optional(i32*).Some(&n);
  let some_n_again: Core.Optional(i32*) = Core.Optional(i32*).Some(&n);
  let some_m: Core.Optional(i32*) = Core.Optional(i32*).Some(&m);
  let none: Core.Optional(i32*) = Core.Optional(i32*).None();
  Core.Print(B(some_n == some_n_again));
  Core.Print(B(some_n == some_m));
  Core.Print(B(none == Core.Optional(i32*).None()));
  Core.Print(B(none == some_n));
  return 0;
}
