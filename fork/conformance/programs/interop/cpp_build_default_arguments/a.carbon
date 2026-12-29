// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import Cpp inline '''c++
int Value(int x = 1);
''';

fn GetA() -> i32 { return Cpp.Value(); }
