// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
//
// A forward declaration of a C++ class changes nothing about it. `Square`,
// `Circle` and `Pentagon` are declared before they are defined, `Triangle` is
// not, and a call through `Shape&` reaches the override of each, whether Carbon
// declares the object, calls the implicit constructor or derives a class.
// `Pentagon` has a virtual function of its own, and only a call of its implicit
// constructor uses it: that constructor must belong to the definition too.
// `Star`, a member class of a class template, is first declared without its
// definition too. `std::ios_base` is declared before it is defined as well, and every standard
// stream derives from it.

import Core library "io";
import Cpp library "<fstream>";
import Cpp library "<sstream>";
import Cpp library "<string>";
import Cpp inline '''
struct Square;
struct Circle;
struct Pentagon;

struct Shape {
  virtual ~Shape() {}
  virtual auto corners() -> int { return 0; }
  virtual auto id() -> int { return 1; }
};
struct Square : Shape {
  auto corners() -> int override { return 4; }
  auto id() -> int override { return 2; }
};
struct Circle : Shape {
  auto id() -> int override { return 3; }
};
struct Pentagon : Shape {
  auto corners() -> int override { return 5; }
  auto id() -> int override { return 4; }
  virtual auto side() -> int { return 1; }
};
struct Triangle : Shape {
  auto corners() -> int override { return 3; }
};
// Clang makes the definition of `Star` only when something needs it.
template <typename T>
struct Drawing {
  struct Star;
};
template <typename T>
struct Drawing<T>::Star : Shape {
  auto id() -> int override { return 5; }
  virtual auto points() -> T { return 1; }
};
using Star = Drawing<int>::Star;

inline auto describe(Shape& s) -> int { return 10 * s.id() + s.corners(); }
''';

// Names `Star` before anything needs its definition.
fn Ignore(unused star: Cpp.Star*) {}

class Hexagon {
  extend base: Cpp.Square;
  override fn corners(unused ref self) -> i32 { return 6; }
}

fn PrintBool(b: bool) {
  if (b) {
    Core.Print(1);
  } else {
    Core.Print(0);
  }
}

fn Run() -> i32 {
  var square: Cpp.Square;
  Core.Print(Cpp.describe(ref square));
  var circle: Cpp.Circle;
  Core.Print(Cpp.describe(ref circle));
  var triangle: Cpp.Triangle;
  Core.Print(Cpp.describe(ref triangle));
  var called: Cpp.Square = Cpp.Square.Square();
  Core.Print(Cpp.describe(ref called));
  var pentagon: Cpp.Pentagon = Cpp.Pentagon.Pentagon();
  Core.Print(Cpp.describe(ref pentagon));
  var star: Cpp.Star;
  Core.Print(Cpp.describe(ref star));
  var hexagon: Hexagon = {.base = Cpp.Square.Square()};
  Core.Print(Cpp.describe(ref hexagon));

  var missing: Cpp.std.ifstream;
  PrintBool(missing.good());
  missing.open("/no/such/directory/file");
  PrintBool(missing.fail());
  PrintBool(missing.good());
  PrintBool(missing.eof());

  var text: Cpp.std.stringstream;
  var n: i32 = 0;
  text << 42;
  PrintBool(text.good());
  text >> n;
  Core.Print(n);
  PrintBool(text.eof());
  PrintBool(text.fail());
  text >> n;
  PrintBool(text.fail());
  return 0;
}
