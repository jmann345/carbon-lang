// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for class_destroy_order_diff.carbon: the same objects in
// C++17, printing as Core.Print does (printf "%d\n").

#include <cstdint>
#include <cstdio>
#include <string>

static auto Print(int n) -> void { printf("%d\n", n); }

struct Text {
  std::string s;
  explicit Text(int n) : s(std::string(40, 'a') + std::to_string(n)) {}
  ~Text() { s = "destroyed"; }
};
struct View {
  const Text* text;
  // NOLINTNEXTLINE(google-explicit-constructor)
  View(const Text& text) : text(&text) {}
  View(const View&) = default;
  ~View() { puts(text->s.c_str()); }
};

struct Source {
  int id;
  ~Source() { Print(-id); }
};
struct Part {
  int id;
  // NOLINTNEXTLINE(google-explicit-constructor)
  Part(const Source& source) : id(source.id) {}
  ~Part() { Print(-id - 1000); }
};
static auto MakeSource(int id) -> Source {
  Print(id);
  return {id};
}

struct First {
  Part part;
  int n;
};
struct Second {
  int n;
  Part part;
};
struct Nested {
  First first;
  Second second;
};
struct Pair {
  Part a;
  Part b;
};
struct Views {
  View a;
  View b;
};

static auto OfFirst(First x) -> void { Print(x.n); }
static auto OfSecond(Second x) -> void { Print(x.n); }
static auto OfNested(Nested x) -> void { Print(x.first.n + x.second.n); }
static auto OfPair(Pair x) -> void { Print(x.a.id + x.b.id); }
static auto OfPart(Part x) -> void { Print(x.id); }
static auto OfValue(const First& x) -> void { Print(x.n); }
static auto OfViews(Views /*x*/) -> void { Print(1); }

struct Object {
  int n;
  auto Method(First x) const -> void { Print(n + x.n); }
};

static auto Parameters() -> void {
  OfFirst({MakeSource(1), 100});
  OfSecond({200, MakeSource(2)});
  OfNested({{MakeSource(3), 100}, {200, MakeSource(4)}});
  OfPair({MakeSource(5), MakeSource(6)});
  OfPair({MakeSource(7), MakeSource(8)});
  OfPart(MakeSource(11));
  OfValue({MakeSource(12), 100});
  const Object object = {300};
  object.Method({MakeSource(13), 100});
  OfViews({Text(14), Text(15)});
}

static auto Result(int id) -> Nested {
  return {{MakeSource(id), 1}, {2, MakeSource(id + 1)}};
}

static auto Variables() -> void {
  {
    Nested a = {{MakeSource(20), 1}, {2, MakeSource(21)}};
  }
  {
    Pair a = {MakeSource(22), MakeSource(23)};
  }
  {
    Nested a = Result(24);
  }
}

struct Cursor {
  Part part;
  int i;
};
struct Counter {
  int id;
  ~Counter() { Print(-id); }
  auto NewCursor() const -> Cursor { return {MakeSource(id + 1), 0}; }
};

static auto Loop() -> void {
  const Counter& range = {30};
  Cursor cursor = range.NewCursor();
  while (++cursor.i <= 2) {
    OfFirst({MakeSource(40 + cursor.i), cursor.i});
  }
}

template <typename T>
static auto Template(T n, const Counter& range) -> void {
  OfFirst({MakeSource(51), n});
  OfSecond({n, MakeSource(52)});
  const Object object = {n};
  object.Method({MakeSource(53), n});
  {
    Cursor cursor = range.NewCursor();
    while (++cursor.i <= 2) {
      OfFirst({MakeSource(60 + cursor.i), n});
    }
  }
  Second a = {n, MakeSource(54)};
}

auto main() -> int {
  Parameters();
  Variables();
  Loop();
  Template<int32_t>(5, {70});
  Template<int16_t>(6, {80});
  return 0;
}
