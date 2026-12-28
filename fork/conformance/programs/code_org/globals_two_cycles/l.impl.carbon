// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "l";

import library "i";
import library "q";

fn GetL() -> i32 { return GetQ(); }
fn GetLater() -> i32 { return GetI(); }
