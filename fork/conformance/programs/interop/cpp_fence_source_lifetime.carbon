// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   123456
//
// The source, parameter and native local have separate lifetimes. Print
// the events after the enclosing Carbon expression has finished.

import Core library "io";
import Cpp inline '''c++
static int trace;
inline void Note(int digit) noexcept {
  trace = trace >= 0 && trace < 1000000 ? 10 * trace + digit : -1;
}
inline int Trace() noexcept { return trace; }
''';

class Source {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      if (self.id == 7) { Cpp.Note(6); } else { Cpp.Note(9); }
    }
  }
}

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      if (self.id == 17) { Cpp.Note(5); } else { Cpp.Note(9); }
    }
  }
}

fn Start(n: i32) -> Source {
  Cpp.Note(1);
  return {.id = n};
}

fn Make(source: Source) -> Ticket {
  Cpp.Note(2);
  return {.id = source.id};
}

inline Cpp '''c++
struct Local {
  ~Local() noexcept { Note(4); }
};
int Change(Carbon::Ticket t, int delta) noexcept(false) {
  Note(3);
  Local local;
  if (delta < 0) throw 1;
  t.id += delta;
  return t.id;
}
''';

fn Exercise() -> i32 { return Cpp.Change(Make(Start(7)), 10); }

fn Run() -> i32 {
  Core.Print(Exercise());
  Core.Print(Cpp.Trace());
  return 0;
}
