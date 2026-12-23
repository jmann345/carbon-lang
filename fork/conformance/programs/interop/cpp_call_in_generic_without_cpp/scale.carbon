// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "scale";

import Cpp inline '''c++
inline int Double(int n) { return 2 * n; }
''';

fn Scale[T: type](unused unit: T, n: i32) -> i32 { return Cpp.Double(n); }
