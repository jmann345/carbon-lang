// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

class Hidden { var n: i32; }

impl Hidden as HasId {
  fn Id() -> i32 { return 2; }
}

fn HiddenIdInImplFile() -> i32 { return Hidden.(HasId.Id)(); }
