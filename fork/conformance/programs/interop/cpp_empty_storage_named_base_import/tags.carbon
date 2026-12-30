// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tags";

base class Tag(N: i32) {}
alias Plain = {.base: Tag(3), .n: i32};
class Derived(N: i32) { extend base: Tag(N); var n: i32; }
