// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Core library "io";

import Cpp inline '''c++
#ifndef LIMIT
#define LIMIT 2
#endif

static int Help() { return 2; }
static int value = 20;
inline int LimitB() { return LIMIT; }
inline int ValueB() { return value; }

namespace {
struct State {
  int other = 0;
  virtual int Get() { return v; }
  int v = 200;
};
State state;
}  // namespace
inline int StateB() { return state.Get(); }

namespace shared {
namespace {
int Nested() { return 2000; }
}  // namespace
inline int NestedB() { return Nested(); }
}  // namespace shared
''';

fn PrintB() {
  Core.Print(Cpp.Help());
  Core.Print(Cpp.LimitB());
  Core.Print(Cpp.shared.NestedB());
}
