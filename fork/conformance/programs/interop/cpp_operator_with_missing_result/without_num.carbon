// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
template <class T, class U>
int AddOr(const T& t, const U& u) {
  if constexpr (requires { int(t + u); }) { return t + u; } else { return -1; }
}
inline int Add(const Carbon::X* x) { return *x + *x; }
inline int AddInt(const Carbon::X* x) { return *x + 1; }
inline int AddBool(const Carbon::X* x) { return AddOr(*x, true); }
inline int AddFloat(const Carbon::X* x) { return AddOr(*x, 1.5f); }
''';

fn AddX(x: X*) -> i32 { return Cpp.Add(x); }
fn AddOne(x: X*) -> i32 { return Cpp.AddInt(x); }
fn AddBool(x: X*) -> i32 { return Cpp.AddBool(x); }
fn AddFloat(x: X*) -> i32 { return Cpp.AddFloat(x); }
