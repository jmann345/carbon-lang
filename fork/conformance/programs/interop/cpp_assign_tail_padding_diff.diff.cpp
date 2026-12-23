// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_assign_tail_padding_diff.carbon.

#include <cstdio>

struct Padded {
  int n;
  signed char m;
  explicit Padded(int n = 0) : n(n), m(1) {}
  Padded(const Padded& other) : n(other.n), m(other.m) {}
  auto operator=(const Padded& other) -> Padded& {
    n = other.n;
    m = other.m;
    return *this;
  }
  ~Padded() {}
};

struct TriviallyCopyable {
  int n;
  signed char m;
  explicit TriviallyCopyable(int n) : n(n), m(1) {}
};

struct Empty {
  explicit Empty(int /*n*/) {}
};

struct PaddedDerived : Padded {
  signed char next = 42;
};

struct TriviallyCopyableDerived : TriviallyCopyable {
  signed char next = 42;
  TriviallyCopyableDerived() : TriviallyCopyable(0) {}
};

struct EmptyDerived : Empty {
  signed char next = 42;
  EmptyDerived() : Empty(0) {}
};

struct Holder {
  [[no_unique_address]] Padded padded;
  signed char next = 42;
};

struct CarbonDerived : Padded {
  explicit CarbonDerived(int n = 0) : Padded(n) {}
};

struct CarbonDerivedDerived : CarbonDerived {
  signed char next = 42;
};

template <typename T>
static auto Set(T* p, const T& value) -> void {
  *p = value;
}

static auto Print(int n) -> void { std::printf("%d\n", n); }

auto main() -> int {
  PaddedDerived a;
  Set<Padded>(&a, Padded(5));
  Print(a.n);
  Print(a.next);

  TriviallyCopyableDerived t;
  Set<TriviallyCopyable>(&t, TriviallyCopyable(5));
  Print(t.n);
  Print(t.next);

  EmptyDerived b;
  Set<Empty>(&b, Empty(5));
  Print(b.next);

  Holder c;
  Set(&c.padded, Padded(6));
  Print(c.padded.n);
  Print(c.next);

  CarbonDerivedDerived d;
  Set<CarbonDerived>(&d, CarbonDerived(7));
  Print(d.n);
  Print(d.next);
  return 0;
}
