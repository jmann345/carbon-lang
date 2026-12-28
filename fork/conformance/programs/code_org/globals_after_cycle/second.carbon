// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "second";

import library "first";

fn GetSecond() -> i32;
fn GetBoth() -> i32 { return GetFirst() + GetSecond(); }
