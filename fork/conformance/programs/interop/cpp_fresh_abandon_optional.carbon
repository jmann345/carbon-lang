// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL the wrapper tries to copy the noncopyable Ticket before a later operand can return early
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   +9 +1 +2 gate1 -2 -1 kept9 none -9 0
//   +9 +1 +2 gate1 +3 gate2 -3 -2 -1 kept9 none -9 0
//   +9 +1 +2 gate1 +3 gate2 take -33 -22 -11 kept9 some -9 112233
//
// Stop after two fresh tickets, after three, or enter Take. Check the
// borrowed ticket after the call's arguments have all been destroyed.

import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

static const void* origin[10];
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
inline void Gate(int at) noexcept { std::printf("gate%d ", at); }
inline void Show(int id, bool ok) noexcept {
  std::printf("kept%d %s ", id, ok ? "some" : "none");
}
inline void Result(int n) noexcept { std::printf("%d\\n", n); }
''';

class Ticket { var part: Cpp.Part; }
fn Make(n: i32) -> Ticket { return {.part = Cpp.Part.Part(n)}; }

inline Cpp '''c++
[[gnu::noinline]] int Take(Carbon::Ticket a, const Carbon::Ticket& kept,
                          Carbon::Ticket b, int x, Carbon::Ticket c,
                          int y) noexcept {
  std::printf("take ");
  if (kept.part.id != 9) std::_Exit(3);
  kept.part.Check();
  a.part.Check();
  b.part.Check();
  c.part.Check();
  a.part.id += x;
  b.part.id += y;
  c.part.id += x + y;
  return 10000 * a.part.id + 100 * b.part.id + c.part.id;
}
''';

fn Gate(stop: i32, at: i32) -> Core.Optional(i32) {
  Cpp.Gate(at);
  if (stop == at) { return Core.Optional(i32).None(); }
  return Core.Optional(i32).Some(10 * at);
}

fn Attempt(ref kept: Ticket, stop: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some(
      Cpp.Take(Make(1), kept, Make(2), Gate(stop, 1)?,
               Make(3), Gate(stop, 2)?));
}

fn Probe(stop: i32) -> i32 {
  var kept: Ticket = Make(9);
  let result: Core.Optional(i32) = Attempt(ref kept, stop);
  Cpp.Show(kept.part.id, result.HasValue());
  return if result.HasValue() then result.Get() else 0;
}

fn Run() -> i32 {
  Cpp.Result(Probe(1));
  Cpp.Result(Probe(2));
  Cpp.Result(Probe(0));
  return 0;
}
