// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "evlib";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n + 1); }

interface HasNumber { let Number: i32; }

fn Second[T: HasNumber](unused x: T) -> i32 { return Pair(T.Number).1; }
