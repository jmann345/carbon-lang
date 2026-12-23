// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for assign_reads_left_operand_diff.carbon.

#include <cstdio>
#include <tuple>

struct Pair {
  int x;
  int y;
};

struct Quad {
  Pair a;
  Pair b;
};

struct Tagged {
  int tag;
  Pair p;
};

struct PairOfPairs {
  Pair x;
  Pair y;
};

static auto SetQuad(Quad* q, const Pair& a, const Pair& b) -> void {
  *q = {a, b};
}

static auto SetTuple(std::tuple<int, int>* t, const int* x, const int* y)
    -> void {
  *t = std::tuple<int, int>(*x, *y);
}

template <typename T>
static auto SetInGeneric(std::tuple<T, T>* t, const T& x, const T& y) -> void {
  *t = std::tuple<T, T>(x, y);
}

template <typename T>
static auto SetInTemplate(T* s, const Pair& x, const Pair& y) -> void {
  *s = {x, y};
}

static auto SetStruct(PairOfPairs* s, const Pair& x, const Pair& y) -> void {
  SetInTemplate(s, x, y);
}

static auto Print(int n) -> void { std::printf("%d\n", n); }

static auto PrintPair(Pair p) -> void { Print(p.x * 10 + p.y); }

static auto PrintTagged(Tagged t) -> void {
  Print(t.tag * 100 + t.p.x * 10 + t.p.y);
}

static auto Identity(int x) -> int { return x; }

static auto ReadX(const Pair* p) -> int { return p->x; }

static auto Swapped(const Pair& p) -> Pair {
  Pair result = {0, 0};
  result.x = p.y;
  result.y = p.x;
  return result;
}

static auto SwappedAt(const Pair* p) -> Pair { return {p->y, p->x}; }

template <typename T>
static auto SwapElements(std::tuple<T, T>& t) -> void {
  t = std::tuple<T, T>(std::get<1>(t), std::get<0>(t));
}

template <typename T>
static auto SwapInTemplate(T& t) -> void {
  t = {t.y, t.x};
}

struct Both {
  int n;
  explicit operator Pair() const { return {n, n}; }
};

struct SwapOf {
  const Pair* p;
  explicit operator Pair() const { return SwappedAt(p); }
};

template <typename T>
static auto ConvertInTemplate(Pair* p, T from) -> void {
  *p = static_cast<Pair>(from);
}

template <typename T>
static auto ConvertElementInTemplate(Tagged& g, T from) -> void {
  g = {g.p.y, static_cast<Pair>(from)};
}

auto main() -> int {
  Quad q = {{1, 2}, {3, 4}};
  q = {q.b, q.a};
  PrintPair(q.a);
  PrintPair(q.b);

  std::tuple<std::tuple<int, int>, int> n = {{1, 2}, 3};
  n = {{std::get<1>(n), std::get<0>(std::get<0>(n))},
       std::get<1>(std::get<0>(n))};
  Print(std::get<0>(std::get<0>(n)) * 100 + std::get<1>(std::get<0>(n)) * 10 +
        std::get<1>(n));

  Pair p = {1, 2};
  Pair* at = &p;
  *at = {p.y, p.x};
  PrintPair(p);

  p = {1, 2};
  p = {Identity(p.y), ReadX(&p)};
  PrintPair(p);

  p = {1, 2};
  p = Swapped(p);
  PrintPair(p);

  p = {1, 2};
  Pair* self = &p;
  p = *self;
  PrintPair(p);

  p = SwappedAt(&p);
  PrintPair(p);

  // C++ needs the order of the class here.
  q = {SwappedAt(&q.b), Swapped(q.a)};
  PrintPair(q.a);
  PrintPair(q.b);

  Tagged g = {5, {1, 2}};
  g = {g.p.x, Swapped(g.p)};
  PrintTagged(g);
  PrintTagged({g.p.x, SwappedAt(&g.p)});

  std::tuple<int, int> t = {1, 2};
  SwapElements(t);
  Print(std::get<0>(t) * 10 + std::get<1>(t));

  std::tuple<Pair, Pair> u = {{1, 2}, {4, 3}};
  SwapElements(u);
  PrintPair(std::get<0>(u));

  p = {1, 2};
  SwapInTemplate(p);
  PrintPair(p);

  ConvertInTemplate(&p, SwapOf{&p});
  PrintPair(p);
  ConvertInTemplate(&p, Both{3});
  PrintPair(p);

  g = {5, {1, 2}};
  ConvertElementInTemplate(g, SwapOf{&g.p});
  PrintTagged(g);
  ConvertElementInTemplate(g, Both{7});
  PrintTagged(g);

  q = {{1, 2}, {3, 4}};
  SetQuad(&q, q.b, q.a);
  PrintPair(q.a);
  PrintPair(q.b);

  t = {1, 2};
  SetTuple(&t, &std::get<1>(t), &std::get<0>(t));
  Print(std::get<0>(t) * 10 + std::get<1>(t));

  u = {{1, 2}, {3, 4}};
  SetInGeneric(&u, std::get<1>(u), std::get<0>(u));
  PrintPair(std::get<0>(u));
  PrintPair(std::get<1>(u));

  PairOfPairs s = {{1, 2}, {3, 4}};
  SetStruct(&s, s.y, s.x);
  PrintPair(s.x);
  PrintPair(s.y);
  return 0;
}
