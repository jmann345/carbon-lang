// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "source";

fn Five() -> i32 { return 5; }

var source: i32 = Five();

fn GetSource() -> i32 { return source; }
