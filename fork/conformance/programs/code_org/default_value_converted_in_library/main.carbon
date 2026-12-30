// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` when it imports a function that has a default value which a conversion makes at run time
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//

import Core library "io";
import library "lib";

fn Run() { Core.Print(Add(1, 3 as i32)); }
