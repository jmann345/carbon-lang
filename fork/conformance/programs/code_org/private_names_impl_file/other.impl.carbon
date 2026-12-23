// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "other";

private class Step {
  fn Size(unused self) -> i32 { return 30; }
}

fn OtherSize() -> i32 {
  let step: Step = {};
  return step.Size();
}
