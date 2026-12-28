// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// KNOWN-FAIL: COMPILE-FAIL the wrapper tries to copy the noncopyable Ticket before the nested call can throw
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   +1 +2 throw unwind -2 -1 failure
//   +1 +2 return leave +3 take -33 -22 -11 112233
//
// Gate's local unwinds inside C++. Only after the exception has been
// caught does Carbon destroy the completed arguments. The final ticket
// is constructed only on success.

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

static const void* origin[4];
struct Part {
  int id, initial;
  explicit Part(int n) noexcept : id(n), initial(n) {
    origin[n] = this;
    std::printf("+%d ", n);
  }
  Part(const Part&) = delete;
  Part(Part&&) = delete;
  void Check() const noexcept {
    if (origin[initial] != this || std::uncaught_exceptions() != 0) {
      std::_Exit(2);
    }
  }
  ~Part() noexcept {
    Check();
    std::printf("-%d ", id);
  }
};
struct Local {
  ~Local() noexcept {
    std::printf("%s ", std::uncaught_exceptions() ? "unwind" : "leave");
  }
};
[[gnu::noinline]] int Gate(int n) {
  Local local;
  if (!n) {
    std::printf("throw ");
    throw 17;
  }
  std::printf("return ");
  return n;
}
inline void Failure() noexcept { std::puts("failure"); }
''';

class Ticket { var part: Cpp.Part; }
fn Make(n: i32) -> Ticket { return {.part = Cpp.Part.Part(n)}; }

inline Cpp '''c++
[[gnu::noinline]] int Take(Carbon::Ticket a, Carbon::Ticket b,
                          int n, Carbon::Ticket c) noexcept {
  std::printf("take ");
  a.part.Check();
  b.part.Check();
  c.part.Check();
  a.part.id += n;
  b.part.id += 2 * n;
  c.part.id += 3 * n;
  return 10000 * a.part.id + 100 * b.part.id + c.part.id;
}
''';

fn Attempt(n: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(
      Cpp.Take(Make(1), Make(2), Cpp.Gate(n)?, Make(3)));
}

fn Probe(n: i32) {
  match (Attempt(n)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Cpp.Exception) => { e; Cpp.Failure(); }
  }
}

fn Run() {
  Probe(0);
  Probe(10);
}
