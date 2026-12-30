// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "first";

import Cpp;

private fn Get(a: i32 = 1) -> i32 { return a; }

inline Cpp '''c++
inline int First() { return Carbon::Get(); }
''';

fn CallFirst() -> i32 { return Cpp.First(); }
