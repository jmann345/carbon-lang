// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Cpp inline '''c++
#ifndef FIRST
#define FIRST
template <template <typename> class Box, typename T>
int First(const Box<T>& box) { return box.first; }
#endif
''';

private class Pair(T: Core.Copy) {
  var second: T;
  var first: T;
}

fn B() -> i32 {
  return Cpp.First({.second = 4, .first = 3} as Pair(i32));
}
