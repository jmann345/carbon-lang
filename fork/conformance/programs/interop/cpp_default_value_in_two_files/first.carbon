// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "first";

import library "lib";
import Cpp;

inline Cpp '''c++
inline int First() { return Carbon::AddOne() * 10 + Carbon::Generic(1); }
''';

fn CallFirst() -> i32 { return Cpp.First(); }
