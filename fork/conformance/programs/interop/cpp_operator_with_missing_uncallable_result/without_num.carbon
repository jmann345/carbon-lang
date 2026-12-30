// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
template <class T, class U>
int AddOr(const T& t, const U& u) {
  if constexpr (requires { t + u; }) { return t + u; } else { return -1; }
}
inline int AddFloat(const Carbon::X* x) { return AddOr(*x, 1.5f); }
''';

fn AddFloat(x: X*) -> i32 { return Cpp.AddFloat(x); }
