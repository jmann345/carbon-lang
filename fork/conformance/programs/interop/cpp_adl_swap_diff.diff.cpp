// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_adl_swap_diff.carbon.

#include <cstdio>

namespace ext {
struct AdlBox {
  int v;
  int swaps;
  static auto Make(int x) -> AdlBox { return AdlBox{x, 0}; }
};

inline auto swap(AdlBox& a, AdlBox& b) -> void {
  int t = a.v;
  a.v = b.v;
  b.v = t;
  a.swaps = a.swaps + 1;
  b.swaps = b.swaps + 1;
}

class FriendBox {
  int v;
  int swaps;

  friend auto swap(FriendBox& a, FriendBox& b) -> void {
    int t = a.v;
    a.v = b.v;
    b.v = t;
    a.swaps = a.swaps + 1;
    b.swaps = b.swaps + 1;
  }

 public:
  explicit FriendBox(int x) : v(x), swaps(0) {}
  static auto Make(int x) -> FriendBox { return FriendBox(x); }
  auto Get() const -> int { return v; }
  auto Swaps() const -> int { return swaps; }
};

struct MemberBox {
  int v;
  int swaps;
  static auto Make(int x) -> MemberBox { return MemberBox{x, 0}; }
  auto swap(MemberBox& other) -> void {
    int t = v;
    v = other.v;
    other.v = t;
    swaps = swaps + 1;
    other.swaps = other.swaps + 1;
  }
};

struct BothBox {
  int v;
  int adl_swaps;
  int member_swaps;
  static auto Make(int x) -> BothBox { return BothBox{x, 0, 0}; }
  auto swap(BothBox& other) -> void {
    int t = v;
    v = other.v;
    other.v = t;
    member_swaps = member_swaps + 1;
    other.member_swaps = other.member_swaps + 1;
  }
  friend auto swap(BothBox& a, BothBox& b) -> void {
    int t = a.v;
    a.v = b.v;
    b.v = t;
    a.adl_swaps = a.adl_swaps + 1;
    b.adl_swaps = b.adl_swaps + 1;
  }
};

template <typename T>
struct Pair {
  T first;
  T second;
  int swaps;
  static auto Make(T a, T b) -> Pair<T> { return Pair<T>{a, b, 0}; }
};

template <typename T>
auto swap(Pair<T>& a, Pair<T>& b) -> void {
  T t0 = a.first;
  a.first = b.first;
  b.first = t0;
  T t1 = a.second;
  a.second = b.second;
  b.second = t1;
  a.swaps = a.swaps + 1;
  b.swaps = b.swaps + 1;
}

using IntPair = Pair<int>;

enum class Tag : int { Low = 1, Mid = 2, High = 3 };

inline auto swap(Tag& a, Tag& b) -> void {
  Tag t = a;
  a = b;
  b = t;
}

inline auto TagToInt(Tag t) -> int { return static_cast<int>(t); }
}  // namespace ext

struct CarbonBox {
  int v;
  int swaps;
  static auto Make(int x) -> CarbonBox { return CarbonBox{x, 0}; }
  auto SwapWith(CarbonBox& other) -> void {
    int t = v;
    v = other.v;
    other.v = t;
    swaps = swaps + 1;
    other.swaps = other.swaps + 1;
  }
};

static auto NextStep(int& state) -> int {
  state = (state * 67 + 23) % 251;
  return state;
}

auto main() -> int {
  int seed = 13;

  auto a1 = ext::AdlBox::Make(NextStep(seed));
  auto a2 = ext::AdlBox::Make(NextStep(seed));
  auto f1 = ext::FriendBox::Make(NextStep(seed));
  auto f2 = ext::FriendBox::Make(NextStep(seed));
  auto m1 = ext::MemberBox::Make(NextStep(seed));
  auto m2 = ext::MemberBox::Make(NextStep(seed));
  auto b1 = ext::BothBox::Make(NextStep(seed));
  auto b2 = ext::BothBox::Make(NextStep(seed));
  auto p1 = ext::IntPair::Make(NextStep(seed), NextStep(seed));
  auto p2 = ext::IntPair::Make(NextStep(seed), NextStep(seed));
  auto t1 = ext::Tag::Low;
  auto t2 = ext::Tag::High;
  auto c1 = CarbonBox::Make(NextStep(seed));
  auto c2 = CarbonBox::Make(NextStep(seed));

  for (int i = 0; i < 3; ++i) {
    swap(a1, a2);
    swap(f1, f2);
    m1.swap(m2);
    swap(b1, b2);
    swap(p1, p2);
    swap(t1, t2);
    c1.SwapWith(c2);

    std::printf("%d\n", a1.v);
    std::printf("%d\n", f1.Get());
    std::printf("%d\n", m1.v);
    std::printf("%d\n", b1.v);
    std::printf("%d\n", p1.first + p1.second);
    std::printf("%d\n", ext::TagToInt(t1));
    std::printf("%d\n", c1.v);
  }

  std::printf("%d\n", a1.swaps);
  std::printf("%d\n", f1.Swaps());
  std::printf("%d\n", m1.swaps);
  std::printf("%d\n", b1.adl_swaps);
  std::printf("%d\n", b1.member_swaps);
  std::printf("%d\n", p1.swaps);
  std::printf("%d\n", c1.swaps);
  return 0;
}
