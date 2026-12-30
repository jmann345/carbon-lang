// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
struct Both {
  Carbon::P* p;
  operator Carbon::P*() const { return p; }
  operator int() const { return 7; }
};

template <class T, class U>
int AddOr(const T& t, const U& u) {
  if constexpr (requires { int(t + u); }) { return t + u; } else { return -1; }
}
inline int AddIfPossible(const Carbon::X* x, Carbon::P* p) {
  return AddOr(*x, Both{p});
}
inline int AddPointerIfPossible(const Carbon::X* x, Carbon::P* p) {
  return AddOr(*x, p);
}
''';

fn InTemplate(x: X*, p: P*) -> i32 { return Cpp.AddIfPossible(x, p); }
fn PointerInTemplate(x: X*, p: P*) -> i32 {
  return Cpp.AddPointerIfPossible(x, p);
}
