// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "extent";

import Cpp inline '''c++
inline constexpr int rows = 42;
''';

fn Rows(generic _: type) -> i32 { return Cpp.rows; }
