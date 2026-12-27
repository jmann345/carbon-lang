// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "relay";

import library "shapes";

base class Relay(W: type) {
  extend base: C(W);
  virtual fn Extra(unused self) -> i32 { return 2; }
}

fn ThroughExtra(obj: Relay(i32)*) -> i32 { return obj->Extra(); }
fn ThroughExtraBool(obj: Relay(bool)*) -> i32 { return obj->Extra(); }
