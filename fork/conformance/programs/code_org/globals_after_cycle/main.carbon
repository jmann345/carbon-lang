// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: first.carbon second.carbon main.carbon first.impl.carbon second.impl.carbon
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// `second` and the two implementation files need each other. `main` needs only
// the one of `first`, but that one reads a global of the other. So `main` comes
// after all of them (F-079).

import Core library "io";
import library "first";

var result: i32 = GetFirst();

fn Run() { Core.Print(result); }
