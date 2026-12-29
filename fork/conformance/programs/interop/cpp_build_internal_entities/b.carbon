// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Core library "io";

import Cpp inline '''c++
#ifndef PAIR
#define PAIR
struct Pair {
  int a, b;
};
#endif

static union {
  int slot;
  float other_slot;
};
namespace {
union {
  int hidden_slot;
  float other_hidden_slot;
};
// The namespace is not complete when these templates are instantiated.
template <class T>
struct Early {
  static constexpr int k = 5;
  static const int* Address() { return &k; }
};
static_assert(Early<int>::k == 5);
template <class T>
struct Explicit {
  static int n;
  static int Next() { return n += 5; }
};
template <class T>
int Explicit<T>::n = 0;
template struct Explicit<int>;
template <class T>
struct Implicit {
  static int n;
  static int Next() { return n += 5; }
};
template <class T>
int Implicit<T>::n = 0;
}  // namespace

static int operator+(Pair p, int x) { return p.a + x + 5; }
static int operator""_k(unsigned long long x) { return 5; }
static int array[2] = {5, 0};
static auto [first, second] = array;
static struct {
  int field = 5;
} unnamed;
static auto lambda = [] {
  static int calls = 0;
  return calls += 5;
};
template <class T>
static int Template(T x) {
  static int calls = 0;
  return calls += x;
}

inline int SlotB() { return slot += 5; }
inline int HiddenSlotB() { return hidden_slot += 5; }
inline int EarlyB() { return *Early<int>::Address(); }
inline int ExplicitB() { return Explicit<int>::Next(); }
inline int ImplicitB() { return Implicit<int>::Next(); }
inline int PlusB() { return Pair{0, 0} + 0; }
inline int LiteralB() { return 0_k; }
inline int BindingB() { return first += 5; }
inline int UnnamedB() { return unnamed.field += 5; }
inline int LambdaB() { return lambda(); }
inline int TemplateB() { return Template(5); }
''';

fn PrintB() {
  Core.Print(Cpp.SlotB());
  Core.Print(Cpp.HiddenSlotB());
  Core.Print(Cpp.EarlyB());
  Core.Print(Cpp.ExplicitB());
  Core.Print(Cpp.ImplicitB());
  Core.Print(Cpp.PlusB());
  Core.Print(Cpp.LiteralB());
  Core.Print(Cpp.BindingB());
  Core.Print(Cpp.UnnamedB());
  Core.Print(Cpp.LambdaB());
  Core.Print(Cpp.TemplateB());
}
