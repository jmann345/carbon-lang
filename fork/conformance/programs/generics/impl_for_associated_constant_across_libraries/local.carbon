// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "local";

import library "base";

class Local {}

impl Constant(HasKey(Local).Key) as HasId {
  fn Id() -> i32 { return 2; }
}

fn IdOfConstant() -> i32 {
  return Constant(HasKey(Local).Key).(HasId.Id)();
}
