// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential oracle for cpp_std_builtin_functions_diff.carbon.

#include <cstdio>
#include <memory>
#include <string>
#include <utility>

struct Sly {
  auto operator&() -> Sly* { return nullptr; }
  int n = 11;
};

struct Point {
  int x;
};

static auto print(int n) -> void { std::printf("%d\n", n); }

auto main() -> int {
  int x = 7;
  print(std::move(x));
  print(std::forward<int>(x));
  print(std::as_const(x));
  print(std::move_if_noexcept(x));

  *std::addressof(x) = 8;
  print(x);
  Sly sly;
  print(std::addressof(sly)->n);

  Point p = {.x = 9};
  print(std::move(p).x);
  print(std::as_const(p).x);

  std::string a = "hello";
  print(static_cast<int>(std::as_const(a).size()));
  const std::string b = std::move(a);
  print(static_cast<int>(b.size()));
  return 0;
}
