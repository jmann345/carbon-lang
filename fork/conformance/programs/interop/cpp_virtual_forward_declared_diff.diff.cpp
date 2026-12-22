// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_virtual_forward_declared_diff.carbon.

#include <cstdio>
#include <fstream>
#include <sstream>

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

struct Hexagon : Square {
  auto corners() -> int override { return 6; }
};

static auto describe(Shape& s) -> int { return 10 * s.id() + s.corners(); }

static auto print(int n) -> void { std::printf("%d\n", n); }

auto main() -> int {
  Square square;
  print(describe(square));
  Circle circle;
  print(describe(circle));
  Triangle triangle;
  print(describe(triangle));
  Square called = Square();
  print(describe(called));
  Pentagon pentagon = Pentagon();
  print(describe(pentagon));
  Star star;
  print(describe(star));
  Hexagon hexagon;
  print(describe(hexagon));

  std::ifstream missing;
  print(missing.good());
  missing.open("/no/such/directory/file");
  print(missing.fail());
  print(missing.good());
  print(missing.eof());

  std::stringstream text;
  int n = 0;
  text << 42;
  print(text.good());
  text >> n;
  print(n);
  print(text.eof());
  print(text.fail());
  text >> n;
  print(text.fail());
  return 0;
}
