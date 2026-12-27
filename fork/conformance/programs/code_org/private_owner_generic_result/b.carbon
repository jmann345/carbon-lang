// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";
import library "holder";

private class Worker {
  var other: i32;
  var value: i32;
}

fn MakeB() -> Holder(Worker) {
  return {.item = {.other = 97, .value = 3}};
}
