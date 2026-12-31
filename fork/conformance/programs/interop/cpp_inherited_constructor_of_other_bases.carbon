// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1523
//   1673
//   1893
//   2523
//   2673
//   2
//
// The base that a class inherits a constructor from can be its second or a
// virtual one, so that it isn't where the object is. If the call leaves out an
// argument, it gets the default of the base's constructor. All other bases and
// fields are made and destroyed as well.

import Core library "io";
import Cpp inline '''c++
inline int alive = 0;
struct Counted {
  int value;
  Counted(int value) : value(value) { ++alive; }
  Counted(const Counted& other) : value(other.value) { ++alive; }
  ~Counted() { --alive; }
};
struct Name { Counted name{1}; };
struct Size {
  int width;
  int height;
  Size(int width = 0, int height = 2) : width(width), height(height) {}
};
struct Second : Name, Size {
  using Size::Size;
  Counted extra{3};
};
struct Middle : virtual Size {
  using Size::Size;
  Counted name{2};
};
struct Virtual : Middle {
  using Middle::Middle;
  Counted extra{3};
};
inline int Take(const Second& s) {
  return s.name.value * 1000 + s.width * 100 + s.height * 10 + s.extra.value;
}
inline int TakeVirtual(const Virtual& v) {
  return v.name.value * 1000 + v.width * 100 + v.height * 10 + v.extra.value;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Take(5));
  Core.Print(Cpp.Take((6, 7)));
  if (true) {
    var s: Cpp.Second = Cpp.Second.Second(8, 9);
    Core.Print(Cpp.Take(s));
  }
  Core.Print(Cpp.TakeVirtual(5));
  let v: Cpp.Virtual = Cpp.Virtual.Virtual(6, 7);
  Core.Print(Cpp.TakeVirtual(v));
  Core.Print(Cpp.alive);
  return 0;
}
