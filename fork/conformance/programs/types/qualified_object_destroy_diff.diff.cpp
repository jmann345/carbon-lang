// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for qualified_object_destroy_diff.carbon: the same
// objects in C++17, printing as Core.Print does (printf "%d\n").

#include <cstdio>

static auto Print(int n) -> void { printf("%d\n", n); }

struct Item {
  int id;
  ~Item() { Print(id); }
};

struct Bottom {
  int id;
  Item item;
  ~Bottom() { Print(id); }
};

struct Middle : Bottom {
  Item item;
};

struct Top : Middle {
  int id;
  ~Top() { Print(id); }
};

// The base subobject of a complete object, because C++ has no objects of an
// abstract class on their own.
struct Shape {
  int id;
  Item item;
  Shape(int id, int item_id) : id(id), item{item_id} {}
  virtual auto Area() const -> int = 0;
  // NOLINTNEXTLINE(cppcoreguidelines-virtual-class-destructor)
  ~Shape() { Print(id); }
};
struct Square final : Shape {
  using Shape::Shape;
  auto Area() const -> int override { return id; }
};

static auto MakeBottom(int id) -> Bottom { return {id, {id + 1}}; }
static auto MakeMiddle(int id) -> Middle { return {{id, {id + 1}}, {id + 2}}; }
static auto MakeTop(int id) -> Top {
  return {{{id, {id + 1}}, {id + 2}}, id + 3};
}

static auto Variables() -> void {
  Bottom a = MakeBottom(10);
  Top b = MakeTop(20);
  const Top c = MakeTop(30);
  const Top d = MakeTop(40);
  Square e(50, 51);
  Bottom f[2] = {MakeBottom(60), MakeBottom(70)};
  Print(1);
}

struct Pair {
  Item x;
  Item y;
};

struct ItemAndMiddle {
  const Item x;
  Middle y;
};

struct Fields {
  Bottom a;
  const Pair b;
  const Pair c;
  ItemAndMiddle d;
};

static auto Aggregates() -> void {
  const Fields fields = {MakeBottom(100),
                         {{110}, {111}},
                         {{120}, {121}},
                         {{130}, MakeMiddle(140)}};
  Print(2);
}

template <typename T>
struct Box {
  T value;
};

template <typename T>
static auto Hold(T /*x*/) -> void {
  Print(3);
}

static auto Generics() -> void {
  Box<Top> a = {MakeTop(200)};
  Box<Bottom> b = {MakeBottom(210)};
  Box<Top> c = {MakeTop(220)};
  Square d(230, 231);
  Square e(235, 236);
  Hold(MakeTop(240));
  Hold(MakeBottom(250));
}

auto main() -> int {
  Variables();
  Aggregates();
  Generics();
  return 0;
}
