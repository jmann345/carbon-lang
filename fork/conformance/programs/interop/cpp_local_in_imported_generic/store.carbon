// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "store";

import Cpp inline '''c++
#ifndef COUNTER_H_
#define COUNTER_H_
struct Counter { int value; };
#endif
''';

fn CountTo[T: type](unused of: T) -> i32 {
  var c: Cpp.Counter;
  c.value = 5;
  return c.value;
}
