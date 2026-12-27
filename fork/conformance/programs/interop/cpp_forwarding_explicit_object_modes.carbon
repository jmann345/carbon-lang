// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   15
//   101
//   11
//   1
//   101
//   77
//   1
//   6
//   6
//   4
//   4
//   1
//   6
//   5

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
  // Explicit receiver, by-value class, then references.
  int Mix(this Box& self, Tok t, int& x, int k = 5) { x = self.n + k; return t.v; }
  int Val(this Box self, int& x, Tok t) { x = 77; self.n = 0; return t.v; }
  template <typename... Gap, typename... Tail>
  int Set(this Box& self, Gap&&..., int& a, Tail&&... tail) { ((tail = &a), ...); return self.n; }
  template <typename Self, typename... Gap, typename Mid, typename... Tail>
  int Deduced(this Self&& self, Gap&&..., int& a, Mid&& m, Tail&&... tail) {
    m = &self.n; ((tail = &a), ...); return sizeof...(Tail); }
};
''';
fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var p: i32* = &old;
  var q: i32* = &old;
  var b: Cpp.Box = Cpp.Box.Box();
  var t: Cpp.Tok = Cpp.Tok.Tok(1);
  Core.Print(b.Mix(t, ref a, 9));
  Core.Print(a);
  Core.Print(b.Mix(t, ref a));
  Core.Print(a);
  Core.Print(t.v);
  Core.Print(b.Val(ref a, t));
  Core.Print(a);
  Core.Print(t.v);
  Core.Print(b.n);
  Core.Print(b.Set(ref a, ref p, ref q));
  a = 4;
  Core.Print(*p);
  Core.Print(*q);
  p = &old; q = &old;
  Core.Print(b.Deduced(ref a, ref p, ref q));
  a = 5;
  Core.Print(*p);
  Core.Print(*q);
}
