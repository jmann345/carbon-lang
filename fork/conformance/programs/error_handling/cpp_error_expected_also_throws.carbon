// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 3
// EXPECT-STDOUT:
//   102
//   1
//   0
//
// A function that returns an expected can also throw. The caller did not ask for the
// exception, so it ends the program and does not become the error of the expected.
// The copy made for the parameter is destroyed before that: the handler of
// `std::terminate` prints how many copies are alive (0).

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>
#include <expected>
struct Counted {
  static inline int copies = 0;
  int id;
  bool copied = false;
  explicit Counted(int i) : id(i) {}
  Counted(const Counted& o) : id(o.id), copied(true) { ++copies; }
  ~Counted() { if (copied) --copies; }
};
inline Counted MakeCounted(int n) { return Counted(n); }
inline void SetHandler() {
  std::set_terminate([] {
    std::printf("%d\\n", Counted::copies);
    std::fflush(stdout);
    std::_Exit(3);
  });
}
inline std::expected<int, int> Find(Counted c, int n) {
  if (n == 0) throw 42;
  if (n < 0) return std::unexpected(-n);
  return c.id;
}
inline int Read(const std::expected<int, int>& x) {
  return x ? x.value() : 100 + x.error();
}
''';

fn Use(n: i32) { Core.Print(Cpp.Read(Cpp.Find(Cpp.MakeCounted(1), n))); }
fn Run() -> i32 {
  Cpp.SetHandler();
  Use(-2);
  Use(5);
  Use(0);
  return 1;
}
