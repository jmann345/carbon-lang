// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

var number: i32 = 77;

interface HasAddress {
  default let Address: i32* = &number;
}

fn Read() -> i32 { return number; }
