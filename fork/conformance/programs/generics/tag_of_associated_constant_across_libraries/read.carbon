// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "read";

import library "types";

fn ReadInt(tag: Tag(HasKey(i32).Key)) -> i32 { return tag.n; }
fn ReadBool(tag: Tag(HasKey(bool).Key)) -> i32 { return tag.n; }
