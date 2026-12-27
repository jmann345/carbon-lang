// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// C++ takes and returns Carbon classes by value. Each class has a C++ member
// that knows its own address and counts what happens to it. The other side of
// the comparison is the same program with C++ classes
// (cpp_carbon_class_by_value_diff.diff.cpp): the same objects are made, copied,
// moved and destroyed, each at its own address. `Double` makes the string of its
// parameter longer, which frees the memory that the string had before.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <functional>
#include <string>
#include <utility>
#include <vector>

struct Tracked {
  static inline int made, copied, moved, gone, wrong_address;
  Tracked* self;
  int id;
  explicit Tracked(int id) : self(this), id(id) { ++made; }
  Tracked(const Tracked& other) : self(this), id(other.id) {
    ++copied;
    wrong_address += other.self != &other;
  }
  Tracked(Tracked&& other) : self(this), id(other.id) {
    ++moved;
    wrong_address += other.self != &other;
  }
  Tracked& operator=(const Tracked& other) {
    id = other.id;
    return *this;
  }
  ~Tracked() {
    ++gone;
    wrong_address += self != this;
  }
};

inline void Show(const char* what, int value) {
  std::printf("%s: %d, made %d copied %d moved %d gone %d wrong %d\\n", what,
              value, Tracked::made, Tracked::copied, Tracked::moved,
              Tracked::gone, Tracked::wrong_address);
}

// How many objects are still there. A call from Carbon can move an object once
// more than C++ does.
inline void ShowRest() {
  std::printf("rest %d wrong %d\\n",
              Tracked::made + Tracked::copied + Tracked::moved - Tracked::gone,
              Tracked::wrong_address);
}

inline std::string LongText() {
  return "a string that is too long to be stored in the object";
}
''';

class Point { var x: i32; var y: i32; }
class Named {
  var place: Point;
  var tracked: Cpp.Tracked;
}
base class Shape { var tracked: Cpp.Tracked; }
class Circle {
  extend base: Shape;
  var radius: i32;
}
class Box(T: type) {
  var n: i32;
  var item: T;
}
class Text { var text: Cpp.std.string; }

fn MakeNamed(n: i32) -> Named {
  return {.place = {.x = n, .y = n}, .tracked = Cpp.Tracked.Tracked(n)};
}
fn MakeCircle(n: i32) -> Circle {
  return {.base = {.tracked = Cpp.Tracked.Tracked(n)}, .radius = n};
}
fn MakeBox(n: i32) -> Box(Cpp.Tracked) {
  return {.n = n, .item = Cpp.Tracked.Tracked(n)};
}
fn MakeText() -> Text { return {.text = Cpp.LongText()}; }
fn IdOf(named: Named) -> i32 { return named.tracked.id; }

inline Cpp '''c++
namespace Classes {
using Carbon::IdOf;
using Carbon::MakeBox;
using Carbon::MakeCircle;
using Carbon::MakeNamed;
using Carbon::MakeText;
using Named = Carbon::Named;
using Circle = Carbon::Circle;
using Text = Carbon::Text;
using Box = Carbon::Box<Tracked>;
}  // namespace Classes

using namespace Classes;

inline int TakeNamed(Named named) { return named.tracked.id + named.place.y; }
inline int TakeCircle(Circle circle) { return circle.tracked.id; }
inline int TakeBox(Box box) { return box.item.id; }
inline Named Pass(Named named) { return named; }
inline Box Later(int n) {
  Box box = MakeBox(n);
  box.n = 1;
  return box;
}
inline int Double(Text text) {
  text.text += text.text;
  return static_cast<int>(text.text.size());
}
struct Taker {
  virtual int Take(Named named) { return named.tracked.id; }
  virtual ~Taker() {}
};
struct LoudTaker : Taker {
  int Take(Named named) override { return named.tracked.id + 100; }
};
inline void Calls() {
  Show("function", TakeNamed(MakeNamed(1)));
  Show("derived", TakeCircle(MakeCircle(2)));
  Show("generic", TakeBox(MakeBox(3)));
  Show("result", Pass(MakeNamed(4)).tracked.id);
  Show("named result", Later(5).item.id);
  int (*pointer)(Named) = &TakeNamed;
  Show("pointer", pointer(MakeNamed(6)));
  std::function<int(Named)> function = [](Named n) { return n.tracked.id; };
  Show("std::function", function(MakeNamed(7)));
  LoudTaker loud;
  Taker& taker = loud;
  Show("virtual", taker.Take(MakeNamed(8)));
  Show("parameter", IdOf(MakeNamed(9)));
  {
    std::vector<Named> names;
    for (int i = 0; i < 3; ++i) {
      names.push_back(MakeNamed(i));
    }
    Show("vector", TakeNamed(names[2]));
  }
  Show("end of vector", 0);
  std::printf("%d\\n", Double(MakeText()));
}
''';

fn CallsFromCarbon() {
  Core.Print(Cpp.TakeNamed(MakeNamed(1)));
  Core.Print(Cpp.TakeCircle(MakeCircle(2)));
  Core.Print(Cpp.TakeBox(MakeBox(3)));
  Core.Print(Cpp.TakeNamed(Cpp.Pass(MakeNamed(4))));
  Core.Print(Cpp.Double(MakeText()));
}

fn Run() -> i32 {
  Cpp.Calls();
  CallsFromCarbon();
  Cpp.ShowRest();
  return 0;
}
