// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "r";

import library "s";

fn One() -> i32 { return 1; }

var value: i32 = One();

fn GetR() -> i32 { return value; }
