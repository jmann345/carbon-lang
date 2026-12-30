// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
struct PointerWithoutNum {
  Carbon::P* p;
  operator Carbon::P*() const { return p; }
};
inline PointerWithoutNum MakePointerWithoutNum(Carbon::P* p) { return {p}; }

struct PointerOrIntWithoutNum {
  Carbon::P* p;
  operator Carbon::P*() const { return p; }
  operator int() const { return 7; }
};

inline int AddDerivedWithoutNum(const Carbon::X* x, Carbon::D* d) { return *x + d; }
template <class T, class U>
int SubtractOrWithoutNum(const T& t, const U& u) {
  if constexpr (requires { int(t - u); }) { return t - u; } else { return -1; }
}
inline int SubtractEitherWithoutNum(const Carbon::X* x, Carbon::P* p) {
  return SubtractOrWithoutNum(*x, PointerOrIntWithoutNum{p});
}
''';

fn AddDerivedWithoutNum(x: X*, d: D*) -> i32 { return Cpp.AddDerivedWithoutNum(x, d); }
fn AddPointerWithoutNum(x: X*, p: P*) -> i32 {
  return *x + Cpp.MakePointerWithoutNum(p);
}
fn SubtractEitherWithoutNum(x: X*, p: P*) -> i32 {
  return Cpp.SubtractEitherWithoutNum(x, p);
}
