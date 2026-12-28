// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   100
//   200
//   4
//   0
//   -1
//
// A std::string that is stored inside the object, one that is too long for
// that, and a std::vector of strings. C++ makes one of them longer afterwards,
// which frees the memory that it had. A wrong or second owner of that memory
// shows.

import Core library "io";
import Cpp inline '''c++
#include <string>
#include <vector>
using Strings = std::vector<std::string>;
inline std::string Text(int n) { if (n < 0) throw 1; return std::string(n, 'x'); }
inline Strings Texts(int n) { if (n < 0) throw 1; return Strings(n, std::string(50, 'y')); }
inline int Length(const std::string& s) {
  return s == std::string(s.size(), 'x') ? static_cast<int>(s.size()) : -2;
}
inline void Double(std::string* _Nonnull s) { *s += *s; }
inline int Count(const Strings& v) {
  int n = 0;
  for (const auto& s : v) n += s == std::string(50, 'y');
  return n;
}
''';

fn Use(n: i32) -> Core.Result((), Cpp.Exception) {
  let short: Cpp.std.string = Cpp.Text(n)?;
  Core.Print(Cpp.Length(short));
  var long: Cpp.std.string = Cpp.Text(n + 97)?;
  Core.Print(Cpp.Length(long));
  Cpp.Double(&long);
  Core.Print(Cpp.Length(long));
  let texts: Cpp.Strings = Cpp.Texts(n + 1)?;
  Core.Print(Cpp.Count(texts));
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Use(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(3);
  Report(-3);
  return 0;
}
