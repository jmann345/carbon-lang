// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: main.carbon first.impl.carbon first.carbon last.carbon
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: OUTPUT-MISMATCH files that need each other are initialized in the order of the command line
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// The files of `globals_implementation_imports_importer`, with the implementation
// file before the file that it imports. No other import goes the other way, so
// `last` can be first here too.

import Core library "io";
import library "last";

var result: i32 = GetThroughLast();

fn Run() { Core.Print(result); }
