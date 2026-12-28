// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   10
//   -4
//   -3
//   20
//   -26
//   -15
//   1526
//   31
//
// Stop once after the C++ factory and once after a typed literal. Only the
// completed arguments are destroyed. The successful call destroys both
// updated fields. Counts gives ten times the factory count plus Take entries.

import Core library "io";
import Cpp;

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

class Ticket { var part: Part; }

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.part = {.id = n}};
  return var;
}

inline Cpp '''c++
static int factories, entries;
inline Carbon::Ticket Factory(int n) noexcept {
  ++factories;
  return Carbon::Make(n);
}
int Take(Carbon::Ticket a, int x, Carbon::Ticket b, int y) {
  ++entries;
  if (y < 0) throw 1;
  a.part.id += x;
  b.part.id += y;
  return 100 * a.part.id + b.part.id;
}
inline int Counts() noexcept { return 10 * factories + entries; }
''';

fn Gate(stop: i32, at: i32, value: i32) -> Core.Optional(i32) {
  if (stop == at) { return Core.Optional(i32).None(); }
  return Core.Optional(i32).Some(value);
}

fn Attempt(stop: i32, n: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some(
      Cpp.Take(Cpp.Factory(n), Gate(stop, 1, 10)?,
               {.part = {.id = n + 1}} as Ticket, Gate(stop, 2, 20)?));
}

fn Run() -> i32 {
  let first: Core.Optional(i32) = Attempt(1, 1);
  if (first.HasValue()) { return 1; }
  Core.Print(Cpp.Counts());
  let second: Core.Optional(i32) = Attempt(2, 3);
  if (second.HasValue()) { return 2; }
  Core.Print(Cpp.Counts());
  let result: Core.Optional(i32) = Attempt(0, 5);
  if (not result.HasValue()) { return 3; }
  Core.Print(result.Get());
  Core.Print(Cpp.Counts());
  return 0;
}
