// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast --clang-arg=-std=c++20
// EXPECT-EXIT: 0
//
// Only items imports tokens. The indirect alias must accept braces and
// use the complete C++ stride. The reader takes native Token pointers,
// so the alias must denote the same type here.

import Core library "io";
import Cpp inline '''c++
#ifndef CARBON_TEST_EMPTY_TOKEN_DEFINED
#define CARBON_TEST_EMPTY_TOKEN_DEFINED
struct alignas(32) Token {};
#endif
using Addr = __UINTPTR_TYPE__;
inline int Gap(const Token* _Nonnull a, const Token* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';
import library "items";

fn Run() {
  var items: array(Item, 2) = ({}, {});
  Core.Print(Cpp.Gap(&items[0], &items[1]));
}
