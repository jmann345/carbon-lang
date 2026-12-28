// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: main.carbon middle.carbon source.carbon
// KNOWN-FAIL: OUTPUT-MISMATCH the globals of the files are initialized in the order of the command line
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// The global of each file reads one of the library that it imports. So the
// library has to be initialized first, whatever the order on the command line
// (F-079).

import Core library "io";
import library "middle";

var result: i32 = GetMiddle() + 1;

fn Run() { Core.Print(result); }
