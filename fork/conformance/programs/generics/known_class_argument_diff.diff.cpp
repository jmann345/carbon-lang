// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential C++17 equivalent of known_class_argument_diff.carbon: a member
// function of a class template specialization has the parameter types that the
// template arguments give, so its arguments convert to them. A deduced
// parameter is a member template's, and an explicit one is an explicit template
// argument. printf("%d\n", ...) mirrors Core.Print's lowering exactly
// (toolchain/lower/handle_call.cpp).

#include <cstdint>
#include <cstdio>
#include <optional>
#include <utility>

struct Point {
  int32_t x;
  int32_t y;
};

static auto Hash(int32_t key) -> int32_t { return key % 7; }
static auto Hash(int64_t key) -> int32_t {
  return static_cast<int32_t>(key % 5);
}
static auto Hash(Point key) -> int32_t { return key.x * 3 + key.y; }

template <typename K>
struct Hasher {
  struct Field {
    K key;
  };

  static auto Of(K key) -> int32_t { return Hash(key); }
  static auto OfPair(std::pair<K, K> keys) -> int32_t {
    return Hash(keys.first) * 100 + Hash(keys.second);
  }
  static auto OfField(Field key) -> int32_t { return Hash(key.key); }
  template <typename V>
  auto Mix(K key, V value) const -> int32_t {
    return Hash(key) * factor + Hash(value);
  }
  auto AddFactor(K key) -> void { factor += Hash(key); }

  int32_t factor;
};

template <typename K>
static auto HashAs(K key) -> int32_t {
  return Hash(key);
}

struct Table {
  auto Find(int64_t key) const -> int32_t { return start + Hash(key); }

  int32_t start;
};

template <typename T>
static auto FindEight(T table) -> int32_t {
  return table.Find(8);
}

auto main() -> int {
  const int16_t small = 9;
  std::printf("%d\n", Hasher<int32_t>::Of(12));
  std::printf("%d\n", Hasher<int32_t>::Of(small));
  std::printf("%d\n", Hasher<int64_t>::Of(static_cast<int32_t>(small)));
  std::printf("%d\n", Hasher<Point>::Of({4, 5}));
  std::printf("%d\n", Hasher<int32_t>::OfPair({8, 9}));
  std::printf("%d\n", Hasher<int32_t>::OfField({13}));
  Hasher<int32_t> hasher = {10};
  hasher.AddFactor(16);
  std::printf("%d\n", hasher.Mix(3, static_cast<int64_t>(small)));
  std::printf("%d\n", HashAs<int32_t>(20));
  const Table table = {40};
  std::printf("%d\n", FindEight(table));
  std::printf("%d\n", std::optional<Point>({1, 2}).value().y);
  return 0;
}
