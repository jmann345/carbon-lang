// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp inline '''c++
#include <mutex>
inline std::mutex MakeMutex() { return std::mutex(); }
''';

class Limits;
base class Queue {
  var lock: Cpp.std.mutex;
  var length: i32;
  fn Queue(limits: Limits) -> Self;
}

class Limits { var maximum: i32; }
fn Queue.Queue(limits: Limits) -> Self {
  return {.lock = Cpp.MakeMutex(), .length = limits.maximum};
}

fn MakeQueue(length: i32) -> Queue {
  return Queue.Queue({.maximum = length});
}
