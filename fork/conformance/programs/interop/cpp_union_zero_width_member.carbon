// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Unions (un-discriminated) + C++ union mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A separator does not hide a real member. The C++ reader must get the
// designated integer from the union after passing it by value.

import Core library "io";
import Cpp inline '''c++
union Active {
  int n;
  unsigned : 0;
};
inline int Read(Active x) { return x.n; }
''';

fn Run() {
  var active: Cpp.Active = {.n = 42};
  Core.Print(Cpp.Read(active));
}
