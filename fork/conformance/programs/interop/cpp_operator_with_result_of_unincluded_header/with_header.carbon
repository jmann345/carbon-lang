// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "with_header";

import library "x";
import Cpp library "<string_view>";

inline Cpp '''c++
template <class T, class U>
int AddOrWithHeader(const T& t, const U& u) {
  if constexpr (requires { int(t + u); }) { return t + u; } else { return -1; }
}
inline int AddFloatWithHeader(const Carbon::X* x) { return AddOrWithHeader(*x, 1.5f); }
''';

fn AddFloatWithHeader(x: X*) -> i32 { return Cpp.AddFloatWithHeader(x); }
