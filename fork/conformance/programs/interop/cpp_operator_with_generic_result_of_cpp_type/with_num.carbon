// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "with_num";

import library "x";
import Cpp inline '''c++
#ifndef NUM_H
#define NUM_H
struct Num { int n; };
#endif
''';

inline Cpp '''c++
inline int Add(const Carbon::X* x) { return *x + 1; }
''';

fn Add(x: X*) -> i32 { return Cpp.Add(x); }
