// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   3
//   -1
//   21
//   -1
//   4022
//   -1
//   301
//   -1
//
// Methods are called with `?`: a static one, an inherited one, a virtual one
// through its second base, and a const one of a virtual base. The values tell a
// wrong object address apart.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct First { virtual int Other() { return 0; } virtual ~First() = default; };
struct Second {
  int second = 20;
  static int Static(int n) { if (n < 0) throw 1; return n; }
  int Add(int n) { if (n < 0) throw 1; second += n; return second; }
  virtual int Virtual(int) { return 0; }
  virtual ~Second() = default;
};
struct Shared {
  int shared = 300;
  int Get(int n) const { if (n < 0) throw 1; return shared + n; }
};
struct Derived : First, Second, virtual Shared {
  int own = 4000;
  int Virtual(int n) override { if (n < 0) throw 1; return own + second + n; }
};
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Static(n: i32) -> Try { return .Success(Cpp.Derived.Static(n)?); }
fn Add(p: Cpp.Derived*, n: i32) -> Try { return .Success(p->Add(n)?); }
fn Virtual(p: Cpp.Second*, n: i32) -> Try { return .Success(p->Virtual(n)?); }
fn Get(p: Cpp.Derived*, n: i32) -> Try { return .Success(p->Get(n)?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  var d: Cpp.Derived = Cpp.Derived.Derived();
  Show(Static(3)); Show(Static(-3)); Show(Add(&d, 1)); Show(Add(&d, -1));
  Show(Virtual(&d, 1)); Show(Virtual(&d, -1)); Show(Get(&d, 1)); Show(Get(&d, -1));
  return 0;
}
