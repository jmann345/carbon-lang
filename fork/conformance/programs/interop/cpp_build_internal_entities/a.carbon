// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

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
  static constexpr int k = 1;
  static const int* Address() { return &k; }
};
static_assert(Early<int>::k == 1);
template <class T>
struct Explicit {
  static int n;
  static int Next() { return n += 1; }
};
template <class T>
int Explicit<T>::n = 0;
template struct Explicit<int>;
template <class T>
struct Implicit {
  static int n;
  static int Next() { return n += 1; }
};
template <class T>
int Implicit<T>::n = 0;
}  // namespace

static int operator+(Pair p, int x) { return p.a + x + 1; }
static int operator""_k(unsigned long long x) { return 1; }
static int array[2] = {1, 0};
static auto [first, second] = array;
static struct {
  int field = 1;
} unnamed;
static auto lambda = [] {
  static int calls = 0;
  return calls += 1;
};
template <class T>
static int Template(T x) {
  static int calls = 0;
  return calls += x;
}

inline int SlotA() { return slot += 1; }
inline int HiddenSlotA() { return hidden_slot += 1; }
inline int EarlyA() { return *Early<int>::Address(); }
inline int ExplicitA() { return Explicit<int>::Next(); }
inline int ImplicitA() { return Implicit<int>::Next(); }
inline int PlusA() { return Pair{0, 0} + 0; }
inline int LiteralA() { return 0_k; }
inline int BindingA() { return first += 1; }
inline int UnnamedA() { return unnamed.field += 1; }
inline int LambdaA() { return lambda(); }
inline int TemplateA() { return Template(1); }
''';

fn PrintA() {
  Core.Print(Cpp.SlotA());
  Core.Print(Cpp.HiddenSlotA());
  Core.Print(Cpp.EarlyA());
  Core.Print(Cpp.ExplicitA());
  Core.Print(Cpp.ImplicitA());
  Core.Print(Cpp.PlusA());
  Core.Print(Cpp.LiteralA());
  Core.Print(Cpp.BindingA());
  Core.Print(Cpp.UnnamedA());
  Core.Print(Cpp.LambdaA());
  Core.Print(Cpp.TemplateA());
}
