// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "values";

interface HasV {
  let V: i32;
}

fn Sum[T: HasV](x: T, n: i32) -> i32 {
  if (n == 0) {
    return 0;
  }
  return T.V + Sum(x, n - 1);
}

fn ClassFirst() -> i32;
fn ClassSecond() -> i32;
fn LambdaFirst() -> i32;
fn LambdaSecond() -> i32;
