// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "last";

import library "first";

fn Six() -> i32 { return 6; }

var last: i32 = Six();

fn GetLast() -> i32 { return last; }

fn GetThroughLast() -> i32 { return GetFirst(); }
