// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   0
//   0
//
// Eight threads call Carbon 1000 times each, and every second call throws. Each
// gets the value or the exception of its own call: the first line counts wrong
// ones. The second counts the arguments that were not destroyed.

import Core library "io";
import Cpp;

fn Ask(n: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp '''c++
#include <carbon/expected.h>

#include <atomic>
#include <thread>
#include <vector>

struct Error { int code; };
struct Obj {
  static inline std::atomic<int> alive = 0;
  Obj() { ++alive; }
  Obj(const Obj&) { ++alive; }
  ~Obj() { --alive; }
};
inline int Check(Obj, int n) { if (n % 2) throw Error{n}; return n; }
inline bool Right(int n) {
  Carbon::expected<int, Carbon::Exception> r = Carbon::Ask(n);
  if (r) return n % 2 == 0 && r.value() == n;
  try { r.error().rethrow(); } catch (const Error& e) { return e.code == n; }
  return false;
}
inline int Wrong() {
  std::atomic<int> wrong = 0;
  std::vector<std::thread> threads;
  for (int i = 0; i < 8; ++i) {
    threads.emplace_back([&wrong, i] {
      for (int k = 0; k < 1000; ++k) wrong += !Right(8 * k + i);
    });
  }
  for (auto& t : threads) t.join();
  return wrong;
}
inline int Alive() { return Obj::alive; }
''';

fn Ask(n: i32) -> Core.Result(i32, Cpp.Exception) {
  return .Success(Cpp.Check(Cpp.Obj.Obj(), n)?);
}

fn Run() -> i32 {
  Core.Print(Cpp.Wrong()); Core.Print(Cpp.Alive());
  return 0;
}
