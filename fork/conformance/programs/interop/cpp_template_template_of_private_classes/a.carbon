// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp inline '''c++
#ifndef FIRST
#define FIRST
template <template <typename> class Box, typename T>
int First(const Box<T>& box) { return box.first; }
#endif
''';

private class Pair(T: Core.Copy) {
  var first: T;
  var second: T;
}

fn A() -> i32 {
  return Cpp.First({.first = 1, .second = 2} as Pair(i32));
}
