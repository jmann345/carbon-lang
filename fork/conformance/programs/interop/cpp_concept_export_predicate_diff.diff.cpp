// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 reference oracle for cpp_concept_export_predicate_diff.carbon.

#include <cstdio>

namespace {

struct Full {
  int v;
  int t;
  auto Get() const -> int { return v; }
  auto Tag() const -> int { return t; }
  auto Scale(int u) const -> int { return v * u; }
  auto Peek() const -> int { return v + t; }
};

struct OnlyGet {
  int v;
  auto Get() const -> int { return v; }
};

struct Plain {
  int v;
};

struct CppDuck {
  int k;
  auto Peek() const -> int { return k * 2; }
};

struct CppPlain {
  int k;
};

auto PickGet(Full t) -> int { return t.Get(); }
auto PickGet(OnlyGet t) -> int { return t.Get(); }
auto PickGet(Plain) -> int { return -1; }
auto PickGet(int) -> int { return -1; }

auto CombineBoth(Full t) -> int { return t.Get() * 10 + t.Tag(); }
auto CombineBoth(OnlyGet) -> int { return -2; }
auto CombineBoth(Plain) -> int { return -2; }

auto ApplyScale(Full t, int u) -> int { return t.Scale(u); }
auto ApplyScale(Full, bool) -> int { return -3; }
auto ApplyScale(OnlyGet, int) -> int { return -3; }

auto ReadPeek(Full t) -> int { return t.Peek(); }
auto ReadPeek(Plain) -> int { return -4; }
auto ReadPeek(CppDuck t) -> int { return t.Peek(); }
auto ReadPeek(CppPlain) -> int { return -4; }

auto RunAll() -> int {
  Full full{7, 3};
  OnlyGet only{11};
  Plain plain{99};
  CppDuck duck{25};
  CppPlain cplain{25};

  int s1 = PickGet(full) + PickGet(only) + PickGet(plain) + PickGet(42);
  int s2 = CombineBoth(full) + CombineBoth(only) + CombineBoth(plain);
  int s3 = ApplyScale(full, 4) + ApplyScale(full, true) + ApplyScale(only, 4);
  int s4 = ReadPeek(full) + ReadPeek(plain) + ReadPeek(duck) + ReadPeek(cplain);
  return s1 * 1000 + s2 * 100 + s3 * 10 + s4;
}

}  // namespace

auto main() -> int {
  Full full{7, 3};
  OnlyGet only{11};
  Plain plain{99};
  std::printf("%d\n", PickGet(full));
  std::printf("%d\n", PickGet(only));
  std::printf("%d\n", PickGet(plain));
  std::printf("%d\n", CombineBoth(full));
  std::printf("%d\n", CombineBoth(only));
  std::printf("%d\n", ApplyScale(full, 4));
  std::printf("%d\n", RunAll());
  return 0;
}
