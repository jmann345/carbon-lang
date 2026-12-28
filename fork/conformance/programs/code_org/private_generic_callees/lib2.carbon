// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib2";

private fn F[T: Core.Copy](unused a: T, b: T) -> T { return b; }

fn Call2[T: Core.Copy](a: T, b: T) -> T { return F(a, b); }
