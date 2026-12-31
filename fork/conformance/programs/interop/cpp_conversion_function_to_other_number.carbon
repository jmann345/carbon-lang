// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   5
//   5
//   5
//   5
//   5
//   5
//   5
//   5
//   5
//   5
//   44
//   253
//   1
//   0
//   6
//   8
//   -7
//   4
//
// C++ can convert the result of a conversion function to another number type.
// Wherever Carbon converts implicitly, the value is that of C++.

import Core library "io";
import Cpp inline '''c++
struct Length {
  double value;
  explicit Length(double value) : value(value) {}
  operator double() const { return value; }
};
struct Count {
  int value;
  explicit Count(int value) : value(value) {}
  operator int() const { return value; }
};
// This conversion changes its object.
struct Ticket {
  short next;
  explicit Ticket(int next) : next(next) {}
  operator short() { return next++; }
};
enum Color : unsigned char { Green = 4 };
struct Paint {
  operator Color() const { return Green; }
};

struct Square {
  int side;
  Square(int side) : side(side) {}
};

inline int TakeInt(int x) { return x; }
inline int TakeIntRef(const int& x) { return x; }
inline int TakeSquare(const Square& s) { return s.side; }
inline int TakeSignedChar(signed char x) { return x; }
inline int TakeUnsignedChar(unsigned char x) { return x; }
inline int TakeBool(bool x) { return x ? 1 : 0; }
inline int TakeLong(long x) { return static_cast<int>(x); }
inline int Twice(double x) { return static_cast<int>(x * 2); }
''';

class Box { var size: i32; }

fn Take(x: i32) -> i32 { return x; }
fn Return(x: Cpp.Length) -> i32 { return x; }
fn InTemplate[template T: type](x: T) -> i32 { return x; }
fn Widen(x: Cpp.Count) -> i64 { return x; }

fn Run() -> i32 {
  // One conversion function, in every place.
  let length: Cpp.Length = Cpp.Length.Length(5.5);
  Core.Print(Cpp.TakeInt(length));
  Core.Print(Cpp.TakeIntRef(length));
  Core.Print(Cpp.Square.Square(length).side);
  Core.Print(Take(length));
  Core.Print(Return(length));
  Core.Print(InTemplate(length));
  var n: i32 = length;
  Core.Print(n);
  let m: i32 = length as i32;
  Core.Print(m);
  var box: Box = {.size = length};
  Core.Print(box.size);
  var pair: (i32, bool) = (length, length);
  Core.Print(pair.0);

  // Other types: narrower, unsigned, `bool`, wider, and from an enumeration.
  Core.Print(Cpp.TakeSignedChar(Cpp.Count.Count(300)));
  Core.Print(Cpp.TakeUnsignedChar(Cpp.Count.Count(-3)));
  Core.Print(Cpp.TakeBool(Cpp.Count.Count(256)));
  Core.Print(Cpp.TakeBool(Cpp.Count.Count(0)));
  var ticket: Cpp.Ticket = Cpp.Ticket.Ticket(3);
  Core.Print(Cpp.Twice(ticket));
  Core.Print(Cpp.Twice(ticket));
  Core.Print(Cpp.TakeLong(Widen(Cpp.Count.Count(-7))));
  Core.Print(Cpp.TakeInt(Cpp.Paint.Paint()));
  return 0;
}
