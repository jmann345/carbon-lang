// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// C++17 differential reference for match_core_match_user_type_diff.carbon

#include <cstdint>
#include <cstdio>
#include <optional>

namespace {

struct PackedSum {
  int32_t tag;
  int32_t first;
  int32_t second;
};

int32_t EvalSum(PackedSum s) {
  if (s.tag == 1) {
    return s.first * 10;
  }
  if (s.tag == 2) {
    return s.first + s.second;
  }
  return -5;
}

template <typename T>
T UnwrapOr(const std::optional<T>& o, T d) {
  return o.value_or(d);
}

int32_t ReadConstOpt(const std::optional<int32_t>& o) {
  return o.has_value() ? (*o + 1) : 0;
}

int32_t DrainOptional(int32_t start) {
  std::optional<int32_t> cur = start;
  int32_t sum = 0;
  while (cur.has_value()) {
    int32_t v = *cur;
    sum += v;
    if (v > 1) {
      cur = v - 1;
    } else {
      cur.reset();
    }
  }
  return sum;
}

}  // namespace

int main() {
  std::printf("%d\n", EvalSum({1, 4, 0}));
  std::printf("%d\n", EvalSum({2, 12, 30}));
  std::printf("%d\n", EvalSum({0, 0, 0}));

  std::optional<int32_t> some_val = 77;
  std::optional<int32_t> none_val;
  std::printf("%d\n", UnwrapOr(some_val, int32_t{0}));
  std::printf("%d\n", UnwrapOr(none_val, int32_t{88}));

  const std::optional<int32_t> const_some = 25;
  const std::optional<int32_t> const_none;
  std::printf("%d\n", ReadConstOpt(const_some));
  std::printf("%d\n", ReadConstOpt(const_none));

  std::printf("%d\n", DrainOptional(5));
  return 0;
}
