// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "library";

import library "seven";

var second: i32 = Seven();

fn GetSecond() -> i32 { return second; }
