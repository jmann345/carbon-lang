// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import P library "user";

fn Read() -> i32 { return P.GetValue(); }

var decoy: i32 = Read();

fn GetDecoy() -> i32 { return decoy; }
