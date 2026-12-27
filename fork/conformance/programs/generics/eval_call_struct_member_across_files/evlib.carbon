// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "evlib";

eval fn Fields(n: i32, m: i32) -> {.a: i32, .b: i32} {
  return {.a = n * m, .b = n - m};
}

interface HasNumber { let Number: i32; }

fn Product[T: HasNumber](unused x: T) -> i32 { return Fields(T.Number, 3).a; }
