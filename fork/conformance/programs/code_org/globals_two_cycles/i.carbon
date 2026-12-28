// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "i";

import library "l";

var from_l: i32 = GetL();

fn GetI() -> i32 { return from_l; }
