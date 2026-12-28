// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: main.carbon library.carbon library.impl.carbon
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: OUTPUT-MISMATCH the globals of the files are initialized in the order of the command line
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A global in the implementation file of a library is initialized before the
// file that imports the library, which reads it through a function (F-079).

import Core library "io";
import library "library";

var result: i32 = Get();

fn Run() { Core.Print(result); }
