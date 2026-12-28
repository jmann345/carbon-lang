// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error does not support a result that is a reference
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//   7
//   8
//   0
//   -1
//   8
//   1
//
// The value that a T&, const T& or T&& result refers to arrives. A reference to
// a class does not own the object: its owner still has it afterwards,
// unchanged, and no other object is left over.

import Core library "io";
import Cpp inline '''c++
struct Owned {
  static inline int alive = 0;
  int id;
  explicit Owned(int id) : id(id) { ++alive; }
  Owned(const Owned& other) : id(other.id) { ++alive; }
  ~Owned() { id = -100; --alive; }
};
inline Owned owned(8);
inline int a = 5, b = 6, c = 7;
inline void Check(int n) { if (n < 0) throw 1; }
inline int& Plain(int n) { Check(n); return a; }
inline const int& Constant(int n) { Check(n); return b; }
inline int&& Expiring(int n) { Check(n); return static_cast<int&&>(c); }
inline const Owned& Shared(int n) { Check(n); return owned; }
''';

fn Read(n: i32) -> Core.Result((), Cpp.Exception) {
  Core.Print(Cpp.Plain(n)?);
  Core.Print(Cpp.Constant(n)?);
  Core.Print(Cpp.Expiring(n)?);
  Core.Print(Cpp.Shared(n)?.id);
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Read(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(1);
  Report(-1);
  Core.Print(Cpp.owned.id);
  Core.Print(Cpp.Owned.alive);
  return 0;
}
