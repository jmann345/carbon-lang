// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: source.carbon middle.carbon main.carbon
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// As `globals_main_before_library`, with the files in the order in which they
// have to be initialized.

import Core library "io";
import library "middle";

var result: i32 = GetMiddle() + 1;

fn Run() { Core.Print(result); }
