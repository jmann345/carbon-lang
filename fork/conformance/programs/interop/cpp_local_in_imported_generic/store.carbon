// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "store";

import Cpp inline '''c++
struct Counter { int value; };
''';

fn CountTo[T: type](unused of: T) -> i32 {
  var c: Cpp.Counter;
  c.value = 5;
  return c.value;
}
