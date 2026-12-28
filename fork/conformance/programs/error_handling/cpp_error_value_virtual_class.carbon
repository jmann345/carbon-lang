// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   16
//   0
//   0
//   0
//
// An object with a virtual function keeps its dynamic type: C++ calls the
// override through the base class. The parts of the class and of its base are
// destroyed as often as they are made.

import Core library "io";
import Cpp inline '''c++
struct Shape {
  static inline int alive = 0;
  Shape() { ++alive; }
  Shape(const Shape&) { ++alive; }
  virtual int Area() const { return -5; }
  virtual ~Shape() { --alive; }
};
struct Square : Shape {
  static inline int squares = 0;
  int side;
  explicit Square(int side) : side(side) { ++squares; }
  Square(const Square& other) : Shape(other), side(other.side) { ++squares; }
  int Area() const override { return side * side; }
  ~Square() override { --squares; }
};
inline Square MakeSquare(int n) { if (n < 0) throw 1; return Square(n); }
inline int AreaOf(const Shape& shape) { return shape.Area(); }
''';

fn Use(n: i32) -> Core.Result((), Cpp.Exception) {
  let square: Cpp.Square = Cpp.MakeSquare(n)?;
  Core.Print(Cpp.AreaOf(square));
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Use(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(-4);
  Report(4);
  Core.Print(Cpp.Shape.alive);
  Core.Print(Cpp.Square.squares);
  return 0;
}
