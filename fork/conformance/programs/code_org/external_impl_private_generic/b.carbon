// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";
import library "iface";

private class Worker(T: type) {}

impl forall [T: type] Worker(T) as Op {
  fn Do(a: i32, b: i32) -> i32 { return a - b; }
}

fn CallB[T: type](unused x: T) -> i32 { return Worker(T).(Op.Do)(7, 4); }
