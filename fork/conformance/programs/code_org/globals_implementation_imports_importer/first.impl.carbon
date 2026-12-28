// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "first";

import library "last";

var value: i32 = GetLast() + 1;

fn GetFirst() -> i32 { return value; }
