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
inline Both MakeBoth(Carbon::P* p) { return Both{p}; }

inline int Add(const Carbon::X* x, Carbon::P* p) { return *x + Both{p}; }
''';

fn InCpp(x: X*, p: P*) -> i32 { return Cpp.Add(x, p); }
fn InCarbon(x: X*, p: P*) -> i32 { return *x + Cpp.MakeBoth(p); }
