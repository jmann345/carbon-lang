// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for abstract_base_destroy_diff.carbon: the same classes
// in C++17, printing as Core.Print does (printf "%d\n").

// NOLINTBEGIN(cppcoreguidelines-virtual-class-destructor)

#include <cstdio>

static auto Print(int n) -> void { printf("%d\n", n); }

struct Item {
  int id;
  explicit Item(int id) : id(id) {}
  Item(const Item& other) : id(other.id + 500) {}
  ~Item() { Print(id); }
};

struct Level1 {
  int id;
  Item item;
  explicit Level1(int id) : id(id), item(id + 1) {}
  Level1(const Level1& other) : id(other.id + 500), item(other.item) {}
  virtual auto Sum() const -> int = 0;
  auto Twice() const -> int { return 2 * Sum(); }
  ~Level1() { Print(id); }
};

struct Level2 : Level1 {
  Item item;
  explicit Level2(int id) : Level1(id), item(id + 2) {}
  virtual auto Name() const -> int { return 2; }
};

struct Level3 : Level2 {
  using Level2::Level2;
  Level3(const Level3&) = default;
  auto Sum() const -> int override { return id + Level2::item.id; }
  ~Level3() { Print(Sum()); }
};

struct Level4 final : Level3 {
  Item item;
  explicit Level4(int id) : Level3(id), item(id + 3) {}
  Level4(const Level4&) = default;
  auto Name() const -> int override { return 4; }
  ~Level4() { Print(Name() * 1000); }
};

static auto SumOf(const Level1& object) -> int { return object.Twice(); }
static auto NameOf(const Level2& object) -> int { return object.Name(); }

static auto ByValue(const Level1& object) -> int { return object.Sum(); }
static auto ByVar(Level4 object) -> void { Print(object.Sum()); }
template <typename T>
static auto Generic(T /*object*/) -> void {
  Print(-1);
}

struct Pair {
  Level3 a;
  Level4 b;
};
struct Fields {
  Level3 a;
  const Level4 b;
};

static auto Objects() -> void {
  Level3 a(10);
  Level4 b(20);
  Print(SumOf(a) + NameOf(a));
  Print(SumOf(b) + NameOf(b));
  const Level4 c(30);
  Pair d = {Level3(40), Level4(50)};
  Level4 e[2] = {Level4(60), Level4(70)};
  Print(SumOf(e[1]));
  Fields f = {Level3(80), Level4(90)};
  Print(-2);
}

static auto Copies() -> void {
  Level4 a(100);
  // NOLINTNEXTLINE(performance-unnecessary-copy-initialization)
  Level4 b = a;
  Print(SumOf(b) + NameOf(b));
  Print(-3);
}

static auto Calls() -> void {
  {
    Level4 unnamed(200);
  }
  {
    Level3 a(210);
    Print(ByValue(a));
  }
  ByVar(Level4(220));
  Generic(Level3(230));
  Generic(Level4(240));
}

auto main() -> int {
  Objects();
  Copies();
  Calls();
  return 0;
}

// NOLINTEND(cppcoreguidelines-virtual-class-destructor)
