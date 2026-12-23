// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for templates_initializer_storage_diff.carbon: the same
// templates in C++17, printing as Core.Print does (printf "%d\n"). The elements
// of a braced list are in the order of the fields here; the elements that the
// Carbon program has in another order have no side effects.

#include <cstdint>
#include <cstdio>

static auto Print(int n) -> void { printf("%d\n", n); }

struct Item {
  int id;
  ~Item() { Print(-id); }
};

static auto Make(int id) -> Item {
  Print(id);
  return {id};
}

struct P {
  Item item;
  int n;
};
struct Nest {
  P p;
  Item last;
};
struct Two {
  Item items[2];
  int n;
};
struct Base {
  Item item;
};
struct Derived : Base {
  int n;
};

static auto Value(const P& p) -> int { return p.item.id * 1000 + p.n; }
static auto ByVar(P p, int n) -> int {
  p.item.id += n;
  return p.item.id * 1000 + p.n;
}
static auto OfNest(const Nest& x) -> int {
  return x.p.item.id * 1000 + x.p.n * 10 + x.last.id;
}
static auto OfTwo(const Two& x) -> int {
  return x.items[0].id * 1000 + x.items[1].id * 100 + x.n;
}
static auto OfDerived(const Derived& x) -> int {
  return x.item.id * 1000 + x.n;
}

static auto Of(int32_t self, const P& p) -> int { return p.n + self; }
static auto Of(int16_t self, const P& p) -> int { return p.n - self; }
static auto Of(int8_t self, const P& p) -> int { return p.n * self; }

template <typename T>
static auto Calls(T n) -> void {
  Print(Value({Make(1), n}));
  Print(Value({Make(2), n}));
  Print(ByVar({Make(3), n}, 1));
  Print(OfNest({{Make(4), n}, Make(5)}));
  Print(OfTwo({{Make(6), Make(7)}, n}));
  Print(OfDerived({{Make(8)}, n}));
  Print(Of(n, {Make(9), 100}));
  Print(P{Make(10), n}.n);
}

template <typename T>
static auto Result(T n) -> P {
  return {Make(11), n};
}

template <typename T>
static auto Bindings(T n) -> void {
  const P& a = {Make(12), n};
  P b = {Make(13), n};
  const P& c = Result(n);
  Print(Value(a) + Value(b) + Value(c));
}

template <typename T>
static auto Constants() -> void {
  constexpr int Number = sizeof(T) * 8;
  Print(Value(P{71, Number}));
  Print(ByVar(P{72, Number}, 1));
  const P& a = P{73, Number};
  P b = P{74, Number};
  Print(OfNest(Nest{P{75, Number}, Item{76}}));
  Print(Value(a) + Value(b) + P{77, 7}.n);
}

static auto Convert(int32_t self) -> Item { return Make(self); }
static auto Convert(int16_t /*self*/) -> Item { return Make(20); }
static auto Convert(int8_t /*self*/) -> Item { return Make(30); }

struct Q {
  int n;
  Item item;
  Item last;
};
static auto OfQ(const Q& q) -> int {
  return q.n * 1000 + q.item.id * 100 + q.last.id;
}
static auto QByVar(Q q) -> int {
  q.item.id += 1;
  return OfQ(q);
}

struct R {
  Q q;
  int k;
};
static auto OfR(const R& r) -> int { return OfQ(r.q) + r.k; }

template <typename T>
static auto Converted(T x, int n) -> void {
  Print(OfQ({n, Convert(x), Make(14)}));
  Print(OfQ({n, Make(15), Convert(x)}));
  Print(QByVar({n, Convert(x), Convert(x)}));
  Print(OfR({{4, Convert(x), Make(21)}, x}));
  const Q& q = {n, Convert(x), Make(16)};
  Q r = {n, Convert(x), Convert(x)};
  Print(OfQ(q) + OfQ(r));
}

static auto Written(int n) -> void {
  Print(Value({Make(2), n}));
  Print(ByVar({Make(3), n}, 1));
  const Nest& x = {{Make(4), n}, Make(5)};
  Q q = {n, Convert(n), Make(16)};
  Print(OfNest(x) + OfQ(q));
}

auto main() -> int {
  Calls<int32_t>(40);
  Calls<int16_t>(41);
  Calls<int8_t>(42);
  Bindings<int32_t>(50);
  Bindings<int16_t>(51);
  Bindings<int8_t>(52);
  Constants<int32_t>();
  Constants<int16_t>();
  Constants<int8_t>();
  Converted<int32_t>(17, 1);
  Converted<int16_t>(18, 2);
  Converted<int8_t>(19, 3);
  Written(60);
  return 0;
}
