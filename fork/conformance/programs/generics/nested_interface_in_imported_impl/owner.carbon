// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import library "base";

class Local {}
impl Wrap(Outer(Local).Key) as HasId {
  fn Id() -> i32 { return 2; }
}

fn Make() -> Wrap(Outer(Local).Key) { return {}; }
fn FromOwner() -> i32 { return Wrap(Outer(Local).Key).(HasId.Id)(); }
