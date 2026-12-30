// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_header";

import library "x";
import Cpp;

inline Cpp '''c++
template <class T, class U>
int AddOrWithoutHeader(const T& t, const U& u) {
  if constexpr (requires { int(t + u); }) { return t + u; } else { return -1; }
}
inline int AddFloatWithoutHeader(const Carbon::X* x) { return AddOrWithoutHeader(*x, 1.5f); }
''';

fn AddFloatWithoutHeader(x: X*) -> i32 { return Cpp.AddFloatWithoutHeader(x); }
