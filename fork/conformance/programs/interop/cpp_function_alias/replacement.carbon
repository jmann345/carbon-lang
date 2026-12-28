// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "replacement";

import Cpp inline '''c++
extern "C" int Weak(int n) noexcept { return n + 100; }
''';
