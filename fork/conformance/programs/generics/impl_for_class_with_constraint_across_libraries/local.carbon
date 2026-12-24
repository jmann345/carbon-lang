// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "local";

import library "base";

class Local {}
impl Local as HasElement {}

impl Wrap(Local) as HasId {
  fn Id() -> i32 { return 2; }
}
