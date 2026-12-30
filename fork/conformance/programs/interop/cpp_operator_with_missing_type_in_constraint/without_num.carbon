// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "x";
import Cpp;

inline Cpp '''c++
inline int Add(const Carbon::X* x) { return *x + *x; }
''';

fn AddInCpp(x: X*) -> i32 { return Cpp.Add(x); }
fn AddInCarbon(x: X*) -> i32 { return Cpp.Add(x); }
