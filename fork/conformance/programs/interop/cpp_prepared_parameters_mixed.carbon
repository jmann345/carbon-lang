// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   817
//   8
//   17
//   2
//   1
//
// A trailing int determines both mutations. Each destructor records its
// value by parameter position, independently of the order of evaluation.
// The final 1 checks identity and reverse cleanup against the actual order.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>

using Address = std::uintptr_t;
static Address origin[2];
static int order[2];
static int observed[2];
static int factories;
static int entries;
static int drops;
static bool valid = true;

inline void Remember(int slot, int* _Nonnull p) noexcept {
  origin[slot] = reinterpret_cast<Address>(p);
  if (factories < 2) order[factories] = slot;
  ++factories;
}

inline void Observe(int slot, int* _Nonnull p) noexcept {
  valid &= drops < 2 && order[1 - drops] == slot &&
           origin[slot] == reinterpret_cast<Address>(p);
  observed[slot] = *p;
  ++drops;
}

inline int Value(int slot) noexcept { return observed[slot]; }
inline int Count() noexcept { return drops; }
inline int Correct() noexcept { return valid && entries == 1 && factories == 2; }
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Observe(0, &self.id); }
  }
}

class Stamp {
  var id: i32;
  var weight: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Observe(1, &self.id); }
  }
}

fn MakeTicket(n: i32) -> Ticket {
  returned var ticket: Ticket = {.id = n};
  Cpp.Remember(0, &ticket.id);
  return var;
}

fn MakeStamp(n: i32) -> Stamp {
  returned var stamp: Stamp = {.id = n, .weight = 2};
  Cpp.Remember(1, &stamp.id);
  return var;
}

inline Cpp '''c++
[[gnu::noinline]] int Mix(Carbon::Ticket a, Carbon::Stamp b, int delta) noexcept {
  ++entries;
  valid &= factories == 2 && drops == 0 && origin[0] != origin[1] &&
           reinterpret_cast<Address>(&a.id) == origin[0] &&
           reinterpret_cast<Address>(&b.id) == origin[1];
  a.id += delta;
  b.id += delta * b.weight;
  return 100 * a.id + b.id;
}
''';

fn Exercise(delta: i32) -> i32 {
  return Cpp.Mix(MakeTicket(3), MakeStamp(7), delta);
}

fn Run() -> i32 {
  Core.Print(Exercise(5));
  Core.Print(Cpp.Value(0));
  Core.Print(Cpp.Value(1));
  Core.Print(Cpp.Count());
  Core.Print(Cpp.Correct());
  return 0;
}
