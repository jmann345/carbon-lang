// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tokens";

import Cpp inline '''c++
#ifndef CARBON_TEST_EMPTY_TOKEN_DEFINED
#define CARBON_TEST_EMPTY_TOKEN_DEFINED
struct alignas(32) Token {};
#endif
''';

alias TokenType = Cpp.Token;
