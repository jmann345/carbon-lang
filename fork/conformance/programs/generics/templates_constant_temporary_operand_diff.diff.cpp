// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// C++ oracle for templates_constant_temporary_operand_diff.carbon.

#include <cstdint>
#include <cstdio>

static void Print(std::int32_t n) { std::printf("%d\n", n); }

struct Counter {
  std::int32_t n;
  std::int32_t Increment() {
    n += 1;
    return n;
  }
  template <typename T>
  std::int32_t Add(T x) {
    n += x;
    return n;
  }
  std::int32_t Get() const { return n; }
  ~Counter() { Print(-n); }
};

struct Update {
  static std::int32_t Go(Counter&& self) {
    self.n += 10;
    return self.n;
  }
  static std::int32_t Go(std::int32_t&& self) {
    self += 20;
    return self;
  }
};

struct Read {
  static std::int32_t Go(const Counter& self) { return self.n; }
  static std::int32_t Go(const std::int32_t& self) { return self; }
};

struct Pair {
  Counter counters[2];
};

static Counter Make(std::int32_t n) { return Counter{n}; }

template <std::int32_t N>
static void OfTemplate() {
  Print(Counter{N}.Increment());
  Print(Counter{N}.Get());
  Print(Counter{N}.Add(N));
  Print(Pair{{{N}, {5}}}.counters[1].Increment());
  Print(Make(N).Increment());
}

template <typename I>
static void OfOther() {
  Print(I::Go(Counter{6}));
  Print(I::Go(Counter{7}.n));
  Print(I::Go(Make(8)));
}

template <std::int32_t N>
static void OfGeneric() {
  Print(Counter{N}.Increment());
  Print(Counter{N}.Get());
}

template <std::int32_t N>
struct Outer {
  template <typename T>
  static void AddTo(T x) {
    Print(Counter{N}.Add(x));
  }
  template <typename I>
  static void Call() {
    Print(I::Go(Counter{N}));
    Print(I::Go(Counter{N}.n));
  }
};

int main() {
  OfTemplate<1>();
  OfTemplate<2>();
  Print(1000);
  OfOther<Update>();
  OfOther<Read>();
  Print(2000);
  OfGeneric<3>();
  OfGeneric<4>();
  Print(3000);
  Outer<30>::AddTo(5);
  Outer<40>::AddTo(6);
  Outer<30>::Call<Update>();
  Outer<40>::Call<Read>();
  return 0;
}
