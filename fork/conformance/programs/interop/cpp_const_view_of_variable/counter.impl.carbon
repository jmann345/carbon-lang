// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "counter";

import Cpp;

// C++ code of this file only knows the variable.
inline Cpp '''c++
template <const int* P> inline int CountUses() {
  static int uses = 0;
  return ++uses;
}
inline int CountInImplFile() { return CountUses<&Carbon::num>(); }
''';

fn CountInImplFile() -> i32 { return Cpp.CountInImplFile(); }
