// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential C++17 equivalent of templates_deduce_class_args_diff.carbon.

#include <cstdint>
#include <cstdio>
#include <optional>

auto Seed(int32_t x) -> int32_t { return x * 5 - 3; }

template <typename T>
struct Holder {
  T item;
};

template <typename T>
struct CopyHolder {
  T item;
};

template <typename T, typename U>
struct Pair {
  T first;
  U second;
};

template <int32_t N>
struct Vec {
  int32_t tag;
};

template <typename T>
struct Box {
  T item;
};

template <typename T>
auto MeasureScore(const Box<T>& b) -> int32_t {
  return static_cast<int32_t>(b.item) + 10;
}

template <typename T>
auto GetHolder(const Holder<T>& h) -> T {
  return h.item;
}

template <typename T>
auto GetHolderPtr(const Holder<T>* h) -> T {
  return h->item;
}

template <typename T>
auto UnwrapNested(const Holder<Holder<T>>& h) -> T {
  return h.item.item;
}

template <typename T, typename U>
auto SumPair(const Pair<T, U>& p) -> int32_t {
  return static_cast<int32_t>(p.first) + static_cast<int32_t>(p.second);
}

template <typename T>
auto GetCopyHolder(const CopyHolder<T>& h) -> T {
  return h.item;
}

template <typename T>
auto UnwrapOptOr(const std::optional<T>& o, T fallback) -> T {
  if (o.has_value()) {
    return *o;
  }
  return fallback;
}

template <int32_t N>
auto SizeVec(const Vec<N>& v) -> int32_t {
  return N + v.tag;
}

auto main() -> int {
  const int32_t s1 = Seed(3);
  const int32_t s2 = Seed(4);
  const int32_t s3 = Seed(6);

  Holder<int32_t> h{s1};
  std::printf("%d\n", GetHolder(h));
  std::printf("%d\n", GetHolderPtr(&h) * 2);

  Holder<Holder<int32_t>> nested{{s2}};
  std::printf("%d\n", UnwrapNested(nested));

  Pair<int32_t, int64_t> p{s1, static_cast<int64_t>(s3)};
  std::printf("%d\n", SumPair(p));

  CopyHolder<int32_t> ch{s2};
  std::printf("%d\n", GetCopyHolder(ch));

  std::printf("%d\n",
              UnwrapOptOr(std::optional<int32_t>(s3), -1) +
                  UnwrapOptOr(std::optional<int32_t>(std::nullopt), 100));

  Vec<5> v{s1};
  std::printf("%d\n", SizeVec(v));

  Box<int32_t> b1{s1};
  Box<int64_t> b2{static_cast<int64_t>(s2)};
  std::printf("%d\n", MeasureScore(b1) + MeasureScore(b2));

  return 0;
}
