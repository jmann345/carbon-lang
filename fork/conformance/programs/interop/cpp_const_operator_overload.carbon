// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 42
//
// Compare the same C++ object before and after restricting it in Carbon.
// The read-only overloads produce 20 and 22.

import Cpp inline '''c++
struct Counter {
  int n;
  int Read() & { return 7; }
  int Read() const & { return n; }
  int operator+(int) & { return 9; }
  int operator+(int delta) const & { return n + delta; }
};
inline Counter& Get() { static Counter c{20}; return c; }
''';

fn Read(p: const Cpp.Counter*) -> i32 {
  return p->Read() + ((*p) + (2 as i32));
}

fn Run() -> i32 {
  if (Cpp.Get().Read() != 7) { return 1; }
  if ((Cpp.Get() + (2 as i32)) != 9) { return 2; }
  return Read(&Cpp.Get());
}
