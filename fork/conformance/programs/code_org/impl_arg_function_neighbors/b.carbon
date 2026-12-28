// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";
import library "base";

private fn Hidden() {}

impl Wrap(typeof(Hidden)) as HasId {
  fn Id() -> i32 { return 22; }
}

fn MakeB() -> Wrap(typeof(Hidden)) { return {}; }
