// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   7
//   -1
//   50
//   -1
//   8
//   -1
//   9
//   -1
//   12
//   -1
//   12
//   -1
//   8
//   -1
//   -1
//
// Each kind of free function is called with `?`, with and without a throw. A
// default argument throws too, and so do a lambda in a std::function and an
// empty std::function.

import Core library "io";
import Cpp;

inline Cpp '''c++
#include <functional>

inline int Over(int n) { if (n < 0) throw 1; return n; }
inline int Over(double d) { if (d < 0) throw 1; return 50; }
namespace A::B { inline int In(int n) { if (n < 0) throw 1; return n + 1; } }
extern "C" inline int Plain(int n) { if (n < 0) throw 1; return n + 2; }
template <typename... T>
int Pack(int n, T...) { if (n < 0) throw 1; return n + 3 + sizeof...(T); }
inline int Next(bool more) { static int n = 5; if (n < 0) throw 1; return more ? n : n = -1; }
inline int Default(int n, int m = Next(true)) { return n + m; }
using Function = std::function<int(int)>;
inline Function Make(int k) { return k == 0 ? Function() : [k](int n) { return Plain(n) + k; }; }
inline int Call(const Function& f, int n) { return f(n); }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Over(n: i32) -> Try { return .Success(Cpp.Over(n)?); }
fn Float(n: f64) -> Try { return .Success(Cpp.Over(n)?); }
fn In(n: i32) -> Try { return .Success(Cpp.A.B.In(n)?); }
fn Plain(n: i32) -> Try { return .Success(Cpp.Plain(n)?); }
fn Pack(n: i32) -> Try { return .Success(Cpp.Pack(n, true, 1 as i32)?); }
fn Default(n: i32) -> Try { return .Success(Cpp.Default(n)?); }
fn Call(k: i32, n: i32) -> Try { return .Success(Cpp.Call(Cpp.Make(k), n)?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Over(7)); Show(Over(-7)); Show(Float(1.0)); Show(Float(-1.0));
  Show(In(7)); Show(In(-7)); Show(Plain(7)); Show(Plain(-7));
  Show(Pack(7)); Show(Pack(-7));
  Show(Default(7)); Cpp.Next(false); Show(Default(7));
  Show(Call(5, 1)); Show(Call(5, -9)); Show(Call(0, 1));
  return 0;
}
