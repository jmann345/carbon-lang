// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   3
//   12
//
// C++ can place a member in the tail padding of its base class or of a
// `[[no_unique_address]]` member. It doesn't do that with the padding of a Carbon
// class, so all `sizeof` bytes of such an object can be written, also as a base
// class. The class has the properties of a C++ class with the same members, and
// its padding is no member. Only a class without fields over a padded C++ class
// has no standard layout, because C++ counts the padding there.

import Core library "io";
import Cpp inline '''c++
#include <cstring>
#include <type_traits>
#include <utility>

// The last 4 bytes are tail padding, which C++ reuses.
struct Padded {
  long a;
  int b;
  Padded() : a(1), b(2) {}
};
''';

base class Data {
  var a: i64;
  var b: i32;
}
base class Private {
  var a: i64;
  private var b: i32;
}
base class Virtual {
  var b: i32;
  virtual fn Get(self) -> i32 { return self.b; }
}
base class Derived {
  extend base: Private;
  var c: i8;
}
base class OnlyBase { extend base: Private; }
base class OverCpp { extend base: Cpp.Padded; }
base class Wide {
  var a: i128;
  var b: i8;
}
base class Generic(T: type) {
  var a: T;
  private var b: i8;
}
class Final {
  var a: i64;
  private var b: i32;
}
base class Empty {}
// On x86-64, the second half of an object goes into another register.
class Floats {
  var a: f64;
  var b: f32;
}
fn SumOfFloats(x: Floats) -> i32 {
  if (x.a == 1.5 and x.b == 2.5) { return 12; }
  return 0;
}

inline Cpp '''c++
template <typename T>
struct WithBase : T {
  signed char next;
};
template <typename T>
struct WithVirtualBase : virtual T {
  signed char next;
};
template <typename T>
struct WithMember {
  [[no_unique_address]] T member;
  signed char next;
};

template <typename T>
constexpr bool MemberKeepsPadding = sizeof(WithMember<T>) > sizeof(T);
template <typename T>
constexpr bool KeepsPadding =
    MemberKeepsPadding<T> && sizeof(WithBase<T>) > sizeof(T) &&
    sizeof(WithVirtualBase<T>) >= sizeof(T) + sizeof(void*);

static_assert(!KeepsPadding<Padded>);
static_assert(KeepsPadding<Carbon::Data>);
static_assert(KeepsPadding<Carbon::Private>);
static_assert(KeepsPadding<Carbon::Virtual>);
static_assert(KeepsPadding<Carbon::Derived>);
static_assert(KeepsPadding<Carbon::OnlyBase>);
static_assert(KeepsPadding<Carbon::OverCpp>);
static_assert(KeepsPadding<Carbon::Wide>);
static_assert(KeepsPadding<Carbon::Generic<int>>);
static_assert(KeepsPadding<Carbon::Generic<long>>);
static_assert(MemberKeepsPadding<Carbon::Final>);

// C++ classes with the members of the Carbon ones, which are `mutable` in C++.
struct DataTwin {
  mutable long a;
  mutable int b;
};
class PrivateTwin {
 public:
  mutable long a;

 private:
  mutable int b;
};
struct WideTwin {
  mutable __int128 a;
  mutable signed char b;
};

template <typename A, typename B>
constexpr bool HaveSameTraits =
    sizeof(A) == sizeof(B) && alignof(A) == alignof(B) &&
    std::is_empty_v<A> == std::is_empty_v<B> &&
    std::is_aggregate_v<A> == std::is_aggregate_v<B> &&
    std::is_standard_layout_v<A> == std::is_standard_layout_v<B> &&
    std::is_trivially_copyable_v<A> == std::is_trivially_copyable_v<B> &&
    std::is_trivially_default_constructible_v<A> ==
        std::is_trivially_default_constructible_v<B> &&
    std::has_unique_object_representations_v<A> ==
        std::has_unique_object_representations_v<B>;
static_assert(HaveSameTraits<Carbon::Data, DataTwin>);
static_assert(HaveSameTraits<Carbon::Private, PrivateTwin>);
static_assert(HaveSameTraits<Carbon::Wide, WideTwin>);
static_assert(!std::is_standard_layout_v<Carbon::OverCpp>);
static_assert(std::is_standard_layout_v<Padded>);
static_assert(std::is_empty_v<Carbon::Empty>);
static_assert(std::is_aggregate_v<Carbon::Data>);

inline int UseMembers() {
  const Carbon::Data uninitialized;
  static_cast<void>(uninitialized);
  Carbon::Data x = {1, 2};
  Carbon::Data y = {.a = 3, .b = 4};
  std::swap(x, y);
  auto [a, b] = x;
  return a + b;
}

[[gnu::noinline]] inline auto Add(Carbon::Floats x, Carbon::Floats y)
    -> Carbon::Floats {
  return {x.a + y.a, x.b + y.b};
}
inline int CallCarbon() {
  return Carbon::SumOfFloats(Add({1, 1}, {0.5, 1.5}));
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.UseMembers());
  // Pass and return a class by value.
  let sum: Floats = Cpp.Add({.a = 0.5, .b = 1.0}, {.a = 0.5, .b = 2.0});
  if (sum.a == 1.0 and sum.b == 3.0) { Core.Print(3); }
  Core.Print(Cpp.CallCarbon());
  return 0;
}
