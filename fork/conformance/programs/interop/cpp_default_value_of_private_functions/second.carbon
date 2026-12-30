// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "second";

import Cpp;

private fn Get(a: i32 = 2) -> i32 { return a; }

inline Cpp '''c++
inline int Second() { return Carbon::Get(); }
''';

fn CallSecond() -> i32 { return Cpp.Second(); }
