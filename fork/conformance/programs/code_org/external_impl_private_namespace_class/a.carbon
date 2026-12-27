// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
import library "iface";

namespace N;
private class N.Worker {}

impl N.Worker as Op {
  fn Do(a: i32, b: i32) -> i32 { return a + b; }
}

fn CallA() -> i32 { return N.Worker.(Op.Do)(7, 4); }
