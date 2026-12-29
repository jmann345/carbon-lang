// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   20
//   3
//   40
//   105
//   106
//   7
//
// The constructor of a C++ class sets each vtable pointer of the object, also if
// two base classes have one, or only a virtual one. A conversion to the `partial` type of the class and
// back changes none of them. For a Carbon class that extends a C++ class, the
// conversion from `partial` sets the pointer to the vtable of the Carbon class
// (docs/design/classes.md, "Partial class type").

import Core library "io";
import Cpp;

inline Cpp '''c++
struct First {
  int n;
  explicit First(int n) : n(n) {}
  virtual ~First() {}
  virtual int Get() const { return n; }
};
struct Second {
  virtual ~Second() {}
  virtual int GetTen() const { return 0; }
};
struct Both : First, Second {
  explicit Both(int n) : First(n) {}
  int GetTen() const override { return n * 10; }
};
struct Virtual : virtual First {
  explicit Virtual(int n) : First(n) {}
};
inline int CallFirst(const First& first) { return first.Get(); }
inline int CallSecond(const Second& second) { return second.GetTen(); }
''';

base class Adapter { adapt Cpp.Both; }

base class OnFirst {
  extend base: Cpp.First;
  override fn Get(self) -> i32 { return 100 + self.n; }
  fn Make(n: i32) -> partial Self { return {.base = Cpp.First.First(n)}; }
}

fn MakeBoth(n: i32) -> partial Cpp.Both { return Cpp.Both.Both(n); }
fn MakeVirtual(n: i32) -> partial Cpp.Virtual { return Cpp.Virtual.Virtual(n); }
fn MakeAdapter(n: i32) -> partial Adapter {
  return Cpp.Both.Both(n) as (partial Adapter);
}

fn Run() -> i32 {
  var a: Cpp.Both = MakeBoth(1);
  Core.Print(Cpp.CallFirst(a));
  var b: Cpp.Both = MakeBoth(2);
  Core.Print(Cpp.CallSecond(b));
  var c: Adapter = MakeAdapter(3);
  Core.Print(Cpp.CallFirst(c as Cpp.Both));
  var d: Adapter = MakeAdapter(4);
  Core.Print(Cpp.CallSecond(d as Cpp.Both));
  var e: OnFirst = OnFirst.Make(5);
  Core.Print(Cpp.CallFirst(e));
  var f: (OnFirst, i32) = (OnFirst.Make(6), 0);
  Core.Print(Cpp.CallFirst(f.0));
  var g: Cpp.Virtual = MakeVirtual(7);
  Core.Print(Cpp.CallFirst(g));
  return 0;
}
