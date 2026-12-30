// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
//
// Keep the original ticket alive across a C++ factory result and an explicit
// copy. Each parameter must be constructed, used and destroyed at one address
// distinct from the original. Neither ticket has a field to store its address.

import Cpp inline '''c++
#include <cstdio>
''';

class Ticket;
fn Record(p: Ticket*, event: i32);

class Ticket {
  impl as Core.Copy {
    fn Op(unused self) -> Self {
      returned var t: Self = {};
      Record(&t, 2);
      return var;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Record(&self, 4); }
  }
}

fn Make() -> Ticket {
  returned var t: Ticket = {};
  Record(&t, 1);
  return var;
}

inline Cpp '''c++
inline void Log(Carbon::Ticket* _Nonnull p, int event) noexcept {
  static const char* names[] = {"original", "factory", "copy", "take", "drop"};
  static Carbon::Ticket* original;
  static Carbon::Ticket* argument;
  if (event == 0) {
    original = p;
  } else if (event == 1 || event == 2) {
    argument = p;
  }
  std::printf("%s %d %d\\n", names[event], p == original, p == argument);
  if (event == 4 && p == argument) {
    argument = nullptr;
  }
}

inline Carbon::Ticket Factory() noexcept { return Carbon::Make(); }
[[gnu::noinline]] void Take(Carbon::Ticket t) noexcept { Log(&t, 3); }
''';

fn Record(p: Ticket*, event: i32) { Cpp.Log(p, event); }

fn Run() {
  var original: Ticket = {};
  Record(&original, 0);
  Cpp.Take(Cpp.Factory());
  Cpp.Take(original.(Core.Copy.Op)());
}
