// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   21
//   -1
//   -1
//   5
//   -1
//   4
//   -1
//   0
//
// The call makes parameters itself: from default arguments, of which the middle
// one throws, and by a copy that throws. The destructor of a parameter throws
// too. Each is a failure of the call that asks, and every object that exists by
// then is destroyed once.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Obj {
  static inline int alive = 0;
  int id;
  Obj(int i) : id(i) { ++alive; }
  Obj(const Obj& o) : id(o.id) { ++alive; }
  ~Obj() { --alive; id = -999; }
};
inline int Alive() { return Obj::alive; }
inline int Next(bool more) { static int n = 3; if (n < 0) throw 1; return more ? n : n = -1; }
inline int Default(int n, const Obj& a = Obj(8), int m = Next(true), Obj b = Obj(9)) {
  if (n < 0) throw 1;
  return n + a.id + m + b.id;
}
struct Copied {
  Obj o;
  Copied(int i) : o(i) {}
  Copied(const Copied& c) : o(c.o) { if (o.id == 6) throw 1; }
};
inline int Copy(const Obj&, Copied c, Obj) { return c.o.id; }
struct Dropped {
  Obj o;
  bool copy = false;
  Dropped(int i) : o(i) {}
  Dropped(const Dropped& d) : o(d.o), copy(true) {}
  ~Dropped() noexcept(false) { if (copy && o.id == 5) throw 1; }
};
inline int Drop(Dropped d) { return d.o.id; }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Default(n: i32) -> Try { return .Success(Cpp.Default(n)?); }
fn Copy(n: i32) -> Try { return .Success(Cpp.Copy(Cpp.Obj.Obj(1), Cpp.Copied.Copied(n), Cpp.Obj.Obj(2))?); }
fn Drop(n: i32) -> Try { return .Success(Cpp.Drop(Cpp.Dropped.Dropped(n))?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Default(1)); Show(Default(-1)); Cpp.Next(false); Show(Default(1));
  Show(Copy(5)); Show(Copy(6)); Show(Drop(4)); Show(Drop(5));
  Core.Print(Cpp.Alive());
  return 0;
}
