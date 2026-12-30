// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
//
// Empty braces need no constructor calls. Each scope exit must run
// Owner's destructor once, then Token's, including when destruction
// starts at the implicit destructor of Nested.

import Core library "io";
import Cpp inline '''c++
inline unsigned trace = 0;
struct Token {
  ~Token() { trace = 10 * trace + 2; }
};
struct Owner {
  [[no_unique_address]] Token token;
  ~Owner() { trace = 10 * trace + 1; }
};
struct Nested {
  [[no_unique_address]] Owner owner;
};
static_assert(__is_empty(Owner) && __is_aggregate(Owner));
static_assert(__is_empty(Nested) && __is_aggregate(Nested));
static_assert(!__is_trivially_destructible(Nested));
inline int Trace() { return static_cast<int>(trace); }
''';

fn Direct() {
  var unused object: Cpp.Owner = {};
  Core.Print(Cpp.Trace());
}

fn Nested() {
  var unused object: Cpp.Nested = {};
  Core.Print(Cpp.Trace());
}

fn Run() {
  Direct();
  Core.Print(Cpp.Trace());
  Nested();
  Core.Print(Cpp.Trace());
}
