// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: main.carbon last.carbon first.carbon first.impl.carbon
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// The implementation file of `first` imports `last`, which imports `first`. So
// `last` has to be initialized before it, and `main` after both (F-079).

import Core library "io";
import library "last";

var result: i32 = GetThroughLast();

fn Run() { Core.Print(result); }
