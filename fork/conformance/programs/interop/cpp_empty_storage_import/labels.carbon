// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "labels";

import Cpp;

base class Label {}

inline Cpp '''c++
inline int Separate(const Carbon::Label* a, const Carbon::Label* b) {
  return __is_empty(Carbon::Label) && sizeof(Carbon::Label) == 1 && a != b;
}
''';

fn CheckLabels(a: Label*, b: Label*) -> i32 {
  return Cpp.Separate(a, b);
}
