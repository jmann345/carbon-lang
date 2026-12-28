// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp inline '''c++
namespace {
struct Local {
  int n;
};
}  // namespace

inline int ReadInA(int n) {
  Local local = {n};
  return local.n;
}
''';

fn FromA(n: i32) -> i32 { return Cpp.ReadInA(n); }
