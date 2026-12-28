// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   6
//   -1
//   8
//   -1
//   -1
//   60
//   -1
//   5
//   -1
//   -6
//   6
//   -6
//   -1
//   0
//
// The arguments of a call with `?` are destroyed once, with and without a
// throw: C++ objects by value and by reference, a std::string, a
// std::unique_ptr, and a Carbon object by reference. In `Nested` the middle
// argument is another call that asks: its failure (-5) ends the outer call
// before the last argument is made. The last line counts the C++ objects that
// are left.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Ticket { return {.id = id}; }

inline Cpp '''c++
#include <memory>
#include <string>

struct Obj {
  static inline int alive = 0;
  int id;
  Obj(int i) : id(i) { ++alive; }
  Obj(const Obj& o) : id(o.id) { ++alive; }
  ~Obj() { --alive; id = -999; }
};
inline int Alive() { return Obj::alive; }
inline int Bad(int n) { if (n < 0) throw 1; return 0; }
inline int Sum(Obj a, int n, Obj b) { if (n == 0) throw 1; return a.id + n + b.id; }
inline int Three(Obj a, const Obj& b, Obj&& c, int n) { return Bad(n) + a.id + b.id + c.id; }
inline std::string Text() { return std::string(60, 'x'); }
inline int Size(std::string s, int n) { return Bad(n) + s.size(); }
inline std::unique_ptr<Obj> Own(int i) { return std::make_unique<Obj>(i); }
inline int Owned(std::unique_ptr<Obj> p, int n) { return Bad(n) + p->id; }
inline int Id(const Carbon::Ticket& t, int n) { return Bad(n) + t.id; }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Three(n: i32) -> Try { return .Success(Cpp.Three(Cpp.Obj.Obj(1), Cpp.Obj.Obj(2), Cpp.Obj.Obj(3), n)?); }
fn Nested(n: i32) -> Try { return .Success(Cpp.Sum(Cpp.Obj.Obj(1), Cpp.Bad(n)? + n, Cpp.Obj.Obj(2))?); }
fn Size(n: i32) -> Try { return .Success(Cpp.Size(Cpp.Text(), n)?); }
fn Owned(n: i32) -> Try { return .Success(Cpp.Owned(Cpp.Own(5), n)?); }
fn Id(n: i32) -> Try { return .Success(Cpp.Id(Make(6), n)?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Three(1)); Show(Three(-1));
  Show(Nested(5)); Show(Nested(0)); Show(Nested(-5));
  Show(Size(1)); Show(Size(-1)); Show(Owned(1)); Show(Owned(-1));
  Show(Id(1)); Show(Id(-1));
  Core.Print(Cpp.Alive());
  return 0;
}
