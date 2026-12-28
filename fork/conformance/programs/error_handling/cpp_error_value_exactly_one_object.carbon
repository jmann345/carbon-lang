// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a declaration of type Core.Result(S, Cpp.Exception) does not ask a C++ call for the error, and S is a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   make 3
//   3
//   1
//   destroy 3
//   -1
//
// The explicit form makes exactly one object, which C++ constructs in its final
// place inside of the Core.Result. A copy or a move prints a line, and a copy
// of the bytes shows in the address that the object keeps.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
struct Tracked {
  const Tracked* self;
  int id;
  explicit Tracked(int id) : self(this), id(id) { printf("make %d\\n", id); }
  Tracked(const Tracked& o) : self(this), id(o.id) { printf("copy %d\\n", id); }
  Tracked(Tracked&& o) : self(this), id(o.id) { printf("move %d\\n", id); }
  ~Tracked() { printf("destroy %d\\n", id); }
};
inline Tracked Make(int n) { if (n < 0) throw 1; return Tracked(n); }
inline int IsInPlace(const Tracked& t) { return t.self == &t; }
''';

fn Report(n: i32) {
  let r: Core.Result(Cpp.Tracked, Cpp.Exception) = Cpp.Make(n);
  match (r) {
    case .Success(t: Cpp.Tracked) => {
      Core.Print(t.id);
      Core.Print(Cpp.IsInPlace(t));
    }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(3);
  Report(-3);
  return 0;
}
