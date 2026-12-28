// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   101
//   -1
//   0
//   1
//   101
//   102
//   -1
//   0
//   1
//   101
//   102
//   2
//   103
//   -2
//   -1
//   0
//   1
//   101
//   102
//   2
//   103
//   -32
//   -11
//   1132
//   1
//
// Stop at the middle scalar, in the second factory's input, then after
// both objects. Only the final attempt can enter the fenced function.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(n: i32) -> Ticket {
  Core.Print(n);
  return {.id = n};
}

fn Read(stop: i32, at: i32, n: i32) -> Core.Optional(i32) {
  Core.Print(100 + at);
  if (stop == at) { return Core.Optional(i32).None(); }
  return Core.Optional(i32).Some(n);
}

inline Cpp '''c++
static int entries;
int Take(Carbon::Ticket a, int delta, Carbon::Ticket b, int scale)
    noexcept(false) {
  ++entries;
  if (scale < 0) throw 1;
  a.id += delta;
  b.id += delta * scale;
  return 100 * a.id + b.id;
}
int Entries() noexcept { return entries; }
''';

fn Attempt(stop: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some(
      Cpp.Take(Make(1), Read(stop, 1, 10)?, Make(Read(stop, 2, 2)?),
               Read(stop, 3, 3)?));
}

fn Run() -> i32 {
  let first: Core.Optional(i32) = Attempt(1);
  if (first.HasValue()) { return 1; }
  Core.Print(Cpp.Entries());
  let second: Core.Optional(i32) = Attempt(2);
  if (second.HasValue()) { return 2; }
  Core.Print(Cpp.Entries());
  let third: Core.Optional(i32) = Attempt(3);
  if (third.HasValue()) { return 3; }
  Core.Print(Cpp.Entries());
  let result: Core.Optional(i32) = Attempt(0);
  if (result.HasValue()) {
    Core.Print(result.Get());
  } else {
    return 4;
  }
  Core.Print(Cpp.Entries());
  return 0;
}
