// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL `?` on a constructor is rejected, because the made object is not a scalar
// EXPECT-STDOUT:
//   3
//   -1
//   0
//
// A constructor that throws has made its members but no object. The call with
// `?` fails, the members are destroyed once, and the destructor of the class
// does not run. The last line counts what is left of both.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Part {
  static inline int alive = 0;
  Part() { ++alive; }
  Part(const Part&) { ++alive; }
  ~Part() { --alive; }
};
struct Pair {
  static inline int alive = 0;
  Part a, b;
  int n;
  Pair(int n) : n(n) { if (n < 0) throw 1; ++alive; }
  Pair(const Pair& p) : a(p.a), b(p.b), n(p.n) { ++alive; }
  ~Pair() { --alive; }
};
inline int Get(const Pair& p) { return p.n; }
inline int Left() { return 100 * Pair::alive + Part::alive; }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Make(n: i32) -> Try {
  let p: Cpp.Pair = Cpp.Pair.Pair(n)?;
  return .Success(Cpp.Get(p));
}
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Make(3)); Show(Make(-1)); Core.Print(Cpp.Left());
  return 0;
}
