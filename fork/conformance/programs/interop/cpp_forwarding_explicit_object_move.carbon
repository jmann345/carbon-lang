// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10020101
//   10020101
//   1
//   1011002
//   1011002
//   1
//   20001
//   20001
//   1

import Core library "io";
import Cpp inline '''c++
struct Tok {
  int v;
  Tok(int v) : v(v) {}
  Tok(const Tok& o) : v(o.v + 100) {}
  Tok(Tok&& o) : v(o.v + 1000) { o.v = -1; }
};
struct Box {
  int n = 6;
  int Imp(Tok a, Tok b) { return a.v * 10000 + b.v; }
  int Exp(this Box& self, Tok a, Tok b) { return a.v * 10000 + b.v; }
  int ImpR(Tok&& a, const Tok& b) { return a.v * 10000 + b.v; }
  int ExpR(this const Box& self, Tok&& a, const Tok& b) { return a.v * 10000 + b.v; }
};
''';
fn Run() {
  var b: Cpp.Box = Cpp.Box.Box();
  var t: Cpp.Tok = Cpp.Tok.Tok(1);
  Core.Print(b.Imp(Cpp.Tok.Tok(2), t));
  Core.Print(b.Exp(Cpp.Tok.Tok(2), t));
  Core.Print(t.v);
  Core.Print(b.Imp(t, Cpp.Tok.Tok(2)));
  Core.Print(b.Exp(t, Cpp.Tok.Tok(2)));
  Core.Print(t.v);
  Core.Print(b.ImpR(Cpp.Tok.Tok(2), t));
  Core.Print(b.ExpR(Cpp.Tok.Tok(2), t));
  Core.Print(t.v);
}
