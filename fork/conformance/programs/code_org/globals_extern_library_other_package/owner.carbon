// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package P library "owner";

import library "user";

fn Seven() -> i32 { return 7; }

var seven: i32 = Seven();

extern fn Get() -> i32 { return seven; }
