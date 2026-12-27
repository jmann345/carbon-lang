// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   1
//
// An inaccessible or deleted assignment operator is irrelevant to construction.
// A named source requires a real copy. Only that copy is destroyed before
// the second print.

import Core library "io";
import Cpp inline '''c++
inline int destroyed = 0;
struct Token {
  int n;
  explicit Token(int n) : n(n) {}
  Token(const Token& other) : n(other.n + 10) {}
  Token& operator=(const Token&) = delete;
  ~Token() { ++destroyed; }
};
''';

fn Run() -> i32 {
  var source: Cpp.Token = Cpp.Token.Token(7);
  var raw: Core.MaybeUnformed(Cpp.Token);
  raw unsafe as Cpp.Token = source;
  Core.Print((raw unsafe as Cpp.Token).n);
  Core.SelfDestruct(ref (raw unsafe as Cpp.Token));
  Core.Print(Cpp.destroyed);
  return 0;
}
