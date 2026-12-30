// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
inline int AddDerived(const Carbon::X* x, Carbon::D* d) { return *x + d; }

struct Pointer {
  Carbon::P* p;
  operator Carbon::P*() const { return p; }
};
inline Pointer MakePointer(Carbon::P* p) { return {p}; }
''';

fn AddDerived(x: X*, d: D*) -> i32 { return Cpp.AddDerived(x, d); }
fn AddPointer(x: X*, p: P*) -> i32 { return *x + Cpp.MakePointer(p); }
