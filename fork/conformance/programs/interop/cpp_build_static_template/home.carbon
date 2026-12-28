// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "home";

import Cpp inline '''c++
template <class T>
static int Next() {
  static int calls = 0;
  return ++calls;
}

int count = 0;
inline int Tick() { return ++count; }
template <class T>
static int registered = Tick();
''';
