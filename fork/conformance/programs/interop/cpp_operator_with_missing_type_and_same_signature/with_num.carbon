// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "with_num";

import library "x";
import Cpp;

inline Cpp '''c++
struct Num { int n; };

struct PointerWithNum {
  Carbon::P* p;
  operator Carbon::P*() const { return p; }
};
inline PointerWithNum MakePointerWithNum(Carbon::P* p) { return {p}; }

struct PointerOrIntWithNum {
  Carbon::P* p;
  operator Carbon::P*() const { return p; }
  operator int() const { return 7; }
};

inline int AddDerivedWithNum(const Carbon::X* x, Carbon::D* d) { return *x + d; }
template <class T, class U>
int SubtractOrWithNum(const T& t, const U& u) {
  if constexpr (requires { int(t - u); }) { return t - u; } else { return -1; }
}
inline int SubtractEitherWithNum(const Carbon::X* x, Carbon::P* p) {
  return SubtractOrWithNum(*x, PointerOrIntWithNum{p});
}
''';

fn AddDerivedWithNum(x: X*, d: D*) -> i32 { return Cpp.AddDerivedWithNum(x, d); }
fn AddPointerWithNum(x: X*, p: P*) -> i32 {
  return *x + Cpp.MakePointerWithNum(p);
}
fn SubtractEitherWithNum(x: X*, p: P*) -> i32 {
  return Cpp.SubtractEitherWithNum(x, p);
}
