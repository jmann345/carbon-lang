// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib1";

private fn F[T: Core.Copy](a: T, unused b: T) -> T { return a; }

fn Call1[T: Core.Copy](a: T, b: T) -> T { return F(a, b); }
