// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 new4 new3 end2 end1 copy3 move4 end0 end3 5 live2
//   new5 new6 end4 end3 copy5 move6 end0 end5 live2
//   new11 new12 new13 new21 new22 new23 1000 end13 end12 end11 copy21 move22 move23 end0 end0 end21 live5
//   1000 end23 end22 end21 end6 end5 live0
//   new1 new3 new4 new6 end3 end1 move4 move6 end0 end0 5 live2
//   new7 end4 move7 end0 live2
//   new11 new12 new13 new14 end12 end11 move14 move13 end0 end0 live4
//   end13 end14 end6 end7 live0
//   new1 new3 new11 new13 end3 endabi2 end1 move11 template abi12 move13 end0 endabi0 end0 15 16 live3
//   end13 endabi12 end11 live0
//   new1 new2 new3 new4 end2 end1 move3 move4 end0 end0 2 live2
//   new5 end3 move5 end0 2 live2
//   new6 new7 end6 copy7 end7 7 live3
//   end7 end4 end5 live0
//
// The C++ objects of a Carbon class, tuple or struct that is assigned to
// (docs/design/moves.md). The new value is complete before the old one is
// destroyed. Then its parts move in the order of their declaration, by the
// constructor that C++ selects, and the C++ objects that were moved from are
// destroyed in the reverse order. No Carbon destructor runs for these. A moved
// object leaves 0 behind, and one that isn't at its own address prints `!`.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>

inline int live = 0;
// Knows its number and its address, and prints what happens to it.
struct Object {
  int n;
  const Object* self = this;
  explicit Object(int n) : n(n) { Print("new"); ++live; }
  Object(const Object& other) : n(other.n) { other.Print("copy"); ++live; }
  Object(Object&& other) : n(other.n) {
    other.Print("move");
    other.n = 0;
    ++live;
  }
  ~Object() { Print("end"); --live; }
  void Print(const char* what) const {
    std::printf("%s%d%s ", what, n, self == this ? "" : "!");
  }
};
struct CopyOnly {
  Object o;
  explicit CopyOnly(int n) : o(n) {}
  CopyOnly(const CopyOnly& other) : o(other.o) {}
};
struct MoveOnly {
  Object o;
  explicit MoveOnly(int n) : o(n) {}
  MoveOnly(MoveOnly&& other) : o(static_cast<Object&&>(other.o)) {}
};
struct Greedy {
  Object o;
  explicit Greedy(int n) : o(n) {}
  Greedy(const Greedy& other) = delete;
  template <typename T>
  explicit Greedy(T&& other) : o(static_cast<Object&&>(other.o)) {
    std::printf("template ");
  }
};
// Its bytes don't move it, although C++ passes it in registers.
struct [[clang::trivial_abi]] InRegisters {
  int n;
  const InRegisters* self = this;
  explicit InRegisters(int n) : n(n) { ++live; }
  InRegisters(InRegisters&& other) : n(other.n) {
    std::printf("abi%d%s ", n, other.self == &other ? "" : "!");
    other.n = 0;
    ++live;
  }
  ~InRegisters() {
    std::printf("endabi%d%s ", n, self == this ? "" : "!");
    --live;
  }
};
struct Dynamic {
  Object o;
  explicit Dynamic(int n) : o(n) {}
  Dynamic(const Dynamic& other) : o(other.o) {}
  virtual ~Dynamic() {}
  virtual int Id() const { return o.n; }
};
inline int CallId(const Dynamic* p) { return p->Id(); }
inline void Show(int n) { std::printf("%d ", n); }
inline void Line() { std::printf("live%d\\n", live); }
''';

class Pair {
  var first: Cpp.CopyOnly;
  var n: i32;
  var second: Cpp.MoveOnly;
}

fn MakePair(a: i32, b: i32) -> Pair {
  return {.first = Cpp.CopyOnly.CopyOnly(a),
          .n = a,
          .second = Cpp.MoveOnly.MoveOnly(b)};
}

// Its destructor runs for the old value, and not for the value that moves.
class Owner {
  private var inner: Pair;
  private var last: Cpp.Object;
  fn Make(n: i32) -> Owner {
    return {.inner = MakePair(n, n + 1), .last = Cpp.Object.Object(n + 2)};
  }
  impl as Core.DestroyImpl { fn Op(unused ref self) { Cpp.Show(1000); } }
}

class Name { adapt Cpp.Object; }
fn MakeName(n: i32) -> Name { return Cpp.Object.Object(n) as Name; }

base class Base {
  var o: Cpp.Object;
  virtual fn Id(unused self) -> i32 { return 1; }
}
class Derived {
  extend base: Base;
  var p: Cpp.Object;
  override fn Id(unused self) -> i32 { return 2; }
}
fn CallCarbonId(p: Base*) -> i32 { return p->Id(); }

class Several {
  var g: Cpp.Greedy;
  var r: Cpp.InRegisters;
  var name: Name;
  var numbers: array(i32, 2);
  var none: array(Cpp.Object, 0);
  var maybe: Core.Optional(i32);
}

fn Classes() {
  var a: Pair = MakePair(1, 2);
  a = {.n = 5, .second = Cpp.MoveOnly.MoveOnly(4),
       .first = Cpp.CopyOnly.CopyOnly(3)};
  Cpp.Show(a.n);
  Cpp.Line();
  let p: Pair* = &a;
  *p = MakePair(5, 6);
  Cpp.Line();
  var b: Owner = Owner.Make(11);
  b = Owner.Make(21);
  Cpp.Line();
}

fn Others() {
  var t: ((Cpp.Object, i32), Cpp.Object) =
      ((Cpp.Object.Object(1), 2), Cpp.Object.Object(3));
  t = ((Cpp.Object.Object(4), 5), Cpp.Object.Object(6));
  Cpp.Show(t.0.1);
  Cpp.Line();
  t.0 = (Cpp.Object.Object(7), 8);
  Cpp.Line();
  var s: {.a: Cpp.Object, .b: Cpp.Object} =
      {.a = Cpp.Object.Object(11), .b = Cpp.Object.Object(12)};
  s = {.b = Cpp.Object.Object(13), .a = Cpp.Object.Object(14)};
  Cpp.Line();
}

fn Kinds() {
  var s: Several = {
      .g = Cpp.Greedy.Greedy(1), .r = Cpp.InRegisters.InRegisters(2),
      .name = MakeName(3), .numbers = (4, 5), .none = (),
      .maybe = Core.Optional(i32).None()};
  s = {.g = Cpp.Greedy.Greedy(11), .r = Cpp.InRegisters.InRegisters(12),
       .name = MakeName(13), .numbers = (14, 15), .none = (),
       .maybe = Core.Optional(i32).Some(16)};
  Cpp.Show(s.numbers[1]);
  Cpp.Show(s.maybe.Get());
  Cpp.Line();
}

fn Dispatch() {
  var d: Derived = {.base = {.o = Cpp.Object.Object(1)},
                    .p = Cpp.Object.Object(2)};
  d = {.base = {.o = Cpp.Object.Object(3)}, .p = Cpp.Object.Object(4)};
  Cpp.Show(CallCarbonId(&d));
  Cpp.Line();
  let p: Base* = &d;
  *p = {.o = Cpp.Object.Object(5)};
  Cpp.Show(CallCarbonId(&d));
  Cpp.Line();
  var c: (Cpp.Dynamic, i32) = (Cpp.Dynamic.Dynamic(6), 0);
  c = (Cpp.Dynamic.Dynamic(7), 0);
  Cpp.Show(Cpp.CallId(&c.0));
  Cpp.Line();
}

fn Run() {
  Classes();
  Cpp.Line();
  Others();
  Cpp.Line();
  Kinds();
  Cpp.Line();
  Dispatch();
  Cpp.Line();
}
