// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp;

private var num: i32 = 1;
alias num_a = num;

inline Cpp '''c++
#ifndef NEXT_H_
#define NEXT_H_
template <int* P> [[gnu::noinline]] inline int Next() {
  static int count = 0;
  return ++count;
}
#endif
inline int NextInA() { return Next<&Carbon::num>(); }
''';

fn NextInA() -> i32 { return Cpp.NextInA(); }
