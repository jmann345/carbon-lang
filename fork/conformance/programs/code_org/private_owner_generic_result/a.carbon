// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
import library "holder";

private class Worker {
  var value: i32;
  var other: i32;
}

fn MakeA() -> Holder(Worker) {
  return {.item = {.value = 11, .other = 98}};
}
