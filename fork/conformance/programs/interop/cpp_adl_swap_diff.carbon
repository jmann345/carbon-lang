// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — open overload sets as extension points (swap etc.)
// EXPECT-EXIT: 0
//
// Differential test for `Core.Swap` on imported C++ types. One checked generic
// swaps through the `swap` that argument-dependent lookup selects: a namespace
// function, a hidden `friend`, a function template, and an overload for a
// scoped enum. A class with both a `friend` and a member `swap` uses the
// `friend`, which its counters show. The same generic swaps a Carbon class
// with its own `impl as Core.Swap`.
//
// A class with only a member `swap` has no `swap` that argument-dependent
// lookup finds, so it does not implement `Core.Swap`: the member is called
// directly, as the C++ side of this test does.

import Core library "io";
import Cpp inline '''c++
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
''';

class CarbonBox {
  var v: i32;
  var swaps: i32;

  fn Make(x: i32) -> Self {
    return {.v = x, .swaps = 0};
  }

  impl as Core.Swap {
    fn Op(ref self, ref other: Self) {
      let t: i32 = self.v;
      self.v = other.v;
      other.v = t;
      self.swaps = self.swaps + 1;
      other.swaps = other.swaps + 1;
    }
  }
}

fn NextStep(ref state: i32) -> i32 {
  state = (state * 67 + 23) % 251;
  return state;
}

fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  a.(Core.Swap.Op)(ref b);
}

fn Run() -> i32 {
  var seed: i32 = 13;

  var a1: Cpp.ext.AdlBox = Cpp.ext.AdlBox.Make(NextStep(ref seed));
  var a2: Cpp.ext.AdlBox = Cpp.ext.AdlBox.Make(NextStep(ref seed));
  var fr1: Cpp.ext.FriendBox = Cpp.ext.FriendBox.Make(NextStep(ref seed));
  var fr2: Cpp.ext.FriendBox = Cpp.ext.FriendBox.Make(NextStep(ref seed));
  var m1: Cpp.ext.MemberBox = Cpp.ext.MemberBox.Make(NextStep(ref seed));
  var m2: Cpp.ext.MemberBox = Cpp.ext.MemberBox.Make(NextStep(ref seed));
  var b1: Cpp.ext.BothBox = Cpp.ext.BothBox.Make(NextStep(ref seed));
  var b2: Cpp.ext.BothBox = Cpp.ext.BothBox.Make(NextStep(ref seed));
  var p1: Cpp.ext.IntPair =
      Cpp.ext.IntPair.Make(NextStep(ref seed), NextStep(ref seed));
  var p2: Cpp.ext.IntPair =
      Cpp.ext.IntPair.Make(NextStep(ref seed), NextStep(ref seed));
  var t1: Cpp.ext.Tag = Cpp.ext.Tag.Low;
  var t2: Cpp.ext.Tag = Cpp.ext.Tag.High;
  var c1: CarbonBox = CarbonBox.Make(NextStep(ref seed));
  var c2: CarbonBox = CarbonBox.Make(NextStep(ref seed));

  var i: i32 = 0;
  while (i < 3) {
    SwapPair(ref a1, ref a2);
    SwapPair(ref fr1, ref fr2);
    m1.swap(ref m2);
    SwapPair(ref b1, ref b2);
    SwapPair(ref p1, ref p2);
    SwapPair(ref t1, ref t2);
    SwapPair(ref c1, ref c2);

    Core.Print(a1.v);
    Core.Print(fr1.Get());
    Core.Print(m1.v);
    Core.Print(b1.v);
    Core.Print(p1.first + p1.second);
    Core.Print(Cpp.ext.TagToInt(t1));
    Core.Print(c1.v);
    i = i + 1;
  }

  Core.Print(a1.swaps);
  Core.Print(fr1.Swaps());
  Core.Print(m1.swaps);
  Core.Print(b1.adl_swaps);
  Core.Print(b1.member_swaps);
  Core.Print(p1.swaps);
  Core.Print(c1.swaps);
  return 0;
}
