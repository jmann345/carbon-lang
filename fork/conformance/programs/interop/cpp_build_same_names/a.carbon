// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Core library "io";

import Cpp inline '''c++
#ifndef LIMIT
#define LIMIT 1
#endif

static int Help() { return 1; }
static int value = 10;
inline int LimitA() { return LIMIT; }
inline int ValueA() { return value; }

namespace {
struct State {
  virtual int Get() { return v; }
  int v = 100;
};
State state;
}  // namespace
inline int StateA() { return state.Get(); }

namespace shared {
namespace {
int Nested() { return 1000; }
}  // namespace
inline int NestedA() { return Nested(); }
}  // namespace shared
''';

fn PrintA() {
  Core.Print(Cpp.Help());
  Core.Print(Cpp.LimitA());
  Core.Print(Cpp.shared.NestedA());
}
