// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "count";

import Cpp inline '''c++
inline int Twice(int n) { return n * 2; }
''';

fn CountTwice[T: type](unused x: T*, n: i32) -> i32 { return Cpp.Twice(n); }
