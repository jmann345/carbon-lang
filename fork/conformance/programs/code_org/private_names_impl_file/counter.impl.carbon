// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "counter";

private class Step {
  fn Size(unused self) -> i32 { return 2; }
}

fn Bump() {
  let step: Step = {};
  count += step.Size();
}

fn Next() -> i32 {
  Bump();
  return count;
}
