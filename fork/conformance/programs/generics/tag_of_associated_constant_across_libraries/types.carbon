// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "types";

interface HasKey(T: type) { let Key: type; }
class Tag[T: type](X: T) { var n: i32; }
