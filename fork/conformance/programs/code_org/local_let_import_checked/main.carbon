// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception


// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 100
//
// The two specializations reuse the library's W twice. Their first
// argument slots still hold 1 and 2, giving 9 and 10.

import library "source";

fn Run() -> i32 { return Count(1) * 10 + Count(2); }
