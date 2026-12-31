// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "replace";

interface Source { fn Make(n: i32) -> Self; }

fn SetValue[T: Source & Core.Movable](p: T*, n: i32) { *p = T.Make(n); }
fn SetArray[T: Source & Core.Movable](ref a: array(T, 2), n: i32) {
  a = (T.Make(n), T.Make(n + 1));
}
