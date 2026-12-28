// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "replacement";

import Cpp inline '''c++
// The label makes this the symbol that `main.carbon` declares as `Weak`.
extern "C" int Replacement(int n) noexcept __asm__("Weak");
extern "C" int Replacement(int n) noexcept { return n + 100; }
''';
