// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
import library "base";

interface Left {}
private constraint Hidden { require impls Left; }

impl Wrap(Hidden) as HasId {
  fn Id() -> i32 { return 41; }
}

fn MakeA() -> Wrap(Hidden) { return {}; }
