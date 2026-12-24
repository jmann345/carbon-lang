// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "keys";

import library "classes";

interface HasKey { let Key: type; }

impl Constant(HasKey.Key) as HasId {
  fn Id() -> i32 { return 2; }
}
impl Wrap(HasElement & HasKey) as HasId {
  fn Id() -> i32 { return 3; }
}
