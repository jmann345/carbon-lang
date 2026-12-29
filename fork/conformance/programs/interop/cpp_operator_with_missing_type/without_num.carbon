// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
inline int Add(const Carbon::X* x) { return *x + *x; }
inline bool Equal(const Carbon::X* x) { return *x == *x; }
''';

fn AddX(x: X*) -> i32 { return Cpp.Add(x); }
fn EqualX(x: X*) -> bool { return Cpp.Equal(x); }
