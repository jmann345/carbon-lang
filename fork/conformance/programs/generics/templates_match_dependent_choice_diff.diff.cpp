// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// C++17 differential reference for templates_match_dependent_choice_diff.carbon

#include <cstdint>
#include <cstdio>
#include <optional>
#include <variant>

namespace {

template <typename T>
struct Circle {
  T r;
};

template <typename T>
struct Rect {
  int32_t w;
  T h;
};

struct Empty {};

template <typename T>
using Shape = std::variant<Circle<T>, Rect<T>, Empty>;

enum class V { A, B };

template <typename T>
int32_t Count(const std::optional<T>& s) {
  return s.has_value() ? 1 : 0;
}

template <typename T>
T Unwrap(const std::optional<T>& s, T d) {
  return s.value_or(d);
}

template <typename T>
T ReadConst(const std::optional<T>& s, T d) {
  return s.value_or(d);
}

template <typename T>
int32_t Big(T t) {
  std::optional<T> s = t;
  if (s.has_value()) {
    return (*s > 2) ? 1 : 2;
  }
  return 0;
}

template <typename T>
int32_t Drain(std::optional<T> cur) {
  int32_t total = 0;
  if (cur.has_value()) {
    total += static_cast<int32_t>(*cur);
  }
  while (cur.has_value()) {
    total += static_cast<int32_t>(*cur);
    cur.reset();
  }
  return total;
}

template <typename T>
int32_t Width(const Shape<T>& s) {
  if (std::holds_alternative<Empty>(s)) {
    return 0;
  }
  if (std::holds_alternative<Circle<T>>(s)) {
    return 1;
  }
  return std::get<Rect<T>>(s).w;
}

template <int32_t N>
int32_t Kind() {
  (void)N;
  V v = V::B;
  return v == V::A ? 1 : 2;
}

template <typename T>
struct Box {
  static int32_t Fill(T t, bool full) {
    std::optional<T> s;
    if (full) {
      s = t;
    }
    return s.has_value() ? 1 : 0;
  }
};

template <typename IntT>
int32_t SmallSigned(IntT x) {
  if (x == 1) {
    return 1;
  }
  if (x == -1) {
    return 2;
  }
  return static_cast<int32_t>(x) + 10;
}

template <typename UIntT>
int32_t SmallUnsigned(UIntT x) {
  if (x == 4) {
    return 40;
  }
  if (x == 2) {
    return 2;
  }
  return 0;
}

}  // namespace

int main() {
  int32_t a = 41;
  int64_t b = 7;

  std::optional<int32_t> none_i32;
  std::optional<int64_t> some_i64 = b;
  std::printf("%d\n", Count(none_i32));
  std::printf("%d\n", Count(some_i64));

  std::optional<int32_t> some_i32 = a;
  std::optional<int64_t> none_i64;
  std::printf("%d\n", Unwrap(some_i32, int32_t{0}));
  std::printf("%d\n", static_cast<int32_t>(Unwrap(none_i64, b)));

  const std::optional<int32_t> const_some = 19;
  const std::optional<int64_t> const_none;
  std::printf("%d\n", ReadConst(const_some, int32_t{0}));
  std::printf("%d\n", static_cast<int32_t>(ReadConst(const_none, int64_t{13})));

  std::printf("%d\n", Big(int32_t{5}));
  std::printf("%d\n", Big(int64_t{0}));

  std::optional<int32_t> twelve_i32 = 12;
  std::printf("%d\n", Drain(twelve_i32));
  std::printf("%d\n", Drain(none_i64));

  Shape<int64_t> rect = Rect<int64_t>{5, 2};
  Shape<int32_t> circle = Circle<int32_t>{3};
  Shape<int32_t> empty = Empty{};
  std::printf("%d\n", Width(rect));
  std::printf("%d\n", Width(circle));
  std::printf("%d\n", Width(empty));

  std::printf("%d\n", Kind<3>());

  std::printf("%d\n", Box<int32_t>::Fill(a, true));
  std::printf("%d\n", Box<int64_t>::Fill(b, false));

  std::printf("%d\n", SmallSigned(int8_t{2}));
  std::printf("%d\n", SmallSigned(int64_t{-1}));
  std::printf("%d\n", SmallSigned(int32_t{1}));

  std::printf("%d\n", SmallUnsigned(uint8_t{4}));
  std::printf("%d\n", SmallUnsigned(uint32_t{2}));
  std::printf("%d\n", SmallUnsigned(uint32_t{9}));

  return 0;
}
