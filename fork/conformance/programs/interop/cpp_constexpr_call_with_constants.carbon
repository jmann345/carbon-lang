// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   15
//   53
//   54
//   52
//   58
//   4
//   7
//   1
//   52
//   85
//   6
//   1
//   4
//
// A call of a `constexpr` C++ function with constant arguments has the value of
// C++, whatever the function returns, and whether or not the call leaves out
// arguments that have a default.

import Core library "io";
import Cpp inline '''c++
#include <string_view>

inline int calls = 0;
constexpr void Count(int by, bool really = true) { if (by > 5) calls += by; }

constexpr int Sum(int a, int b = 3, int c = 1) { return a + b + c; }

struct Point {
  int x;
  int y;
  constexpr Point(int x, int y = 2) : x(x), y(y) {}
};
struct Named : Point {
  using Point::Point;
  int extra = 6;
};
constexpr Point MakePoint(int x, int y = 3) { return Point(x, y); }

constexpr std::string_view Suffix(std::size_t from = 1) {
  return std::string_view("abcde").substr(from);
}
inline int Size(std::string_view text) { return static_cast<int>(text.size()); }

inline constexpr int numbers[] = {5, 6, 7};
constexpr const int& Number(int index = 2) { return numbers[index]; }
constexpr const int* NoNumber(int) { return nullptr; }
inline bool IsNull(const int* number) { return number == nullptr; }

constexpr double Scale(double by, double value = 17.0) { return by * value; }

constexpr const int* Pick(int a, int b = 1) {
  static constexpr int one = 6, two = 7;
  return a == b ? &one : &two;
}
typedef int Vector __attribute__((vector_size(16)));
inline Vector vector = {1, 2, 3, 4};
constexpr const void* First(int a, int b = 1) {
  return a == b ? &vector : &vector + 1;
}
inline int Read(const void* number) { return *static_cast<const int*>(number); }

constexpr int Next(int a, int b = 3) { return a + b; }
inline int InBlock() {
  // Another default argument, which only holds in this block.
  constexpr int Next(int a, int b = 5);
  return Next(1);
}
''';

fn Print(p: Cpp.Point) { Core.Print(p.x * 10 + p.y); }

fn Run() {
  let bound: array(i32, Cpp.Sum(1, 3, 1)) = (1, 2, 3, 4, 5);
  Core.Print(bound[4]);
  Cpp.Count(7);
  Cpp.Count(8, false);
  Core.Print(Cpp.calls);
  Print(Cpp.MakePoint(5));
  Print(Cpp.MakePoint(5, 4));
  Print(Cpp.Point.Point(5));
  let named: Cpp.Named = Cpp.Named.Named(5);
  Core.Print(named.x * 10 + named.y + named.extra);
  Core.Print(Cpp.Size(Cpp.Suffix()));
  Core.Print(Cpp.Number());
  Core.Print(if Cpp.IsNull(Cpp.NoNumber(1)) then 1 else 0);
  Print(5 as Cpp.Point);
  Core.Print(Cpp.Scale(5.0) unsafe as i32);
  Core.Print(Cpp.Read(Cpp.Pick(1)));
  Core.Print(Cpp.Read(Cpp.First(1)));
  Core.Print(Cpp.Next(1));
}
