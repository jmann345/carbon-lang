// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";
import library "base";

interface Right {}
private constraint Hidden { require impls Right; }

impl Wrap(Hidden) as HasId {
  fn Id() -> i32 { return 52; }
}

fn MakeB() -> Wrap(Hidden) { return {}; }
