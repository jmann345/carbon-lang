// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "middle";

import library "source";

var middle: i32 = GetSource() + 1;

fn GetMiddle() -> i32 { return middle; }
