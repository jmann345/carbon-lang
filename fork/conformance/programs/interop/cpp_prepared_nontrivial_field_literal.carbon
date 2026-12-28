// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH passing a fresh class literal to C++ copies its nontrivial field and destroys two objects
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   1004
//   0
//
// The field is initialized directly. Copying the whole literal would run
// Part's C++ copy constructor and destroy two Ticket objects.

import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
struct Part {
  int id;
  explicit Part(int n) noexcept : id(n) {}
  Part(const Part& p) noexcept : id(p.id + 10) { ++copies; }
};
inline int Copies() noexcept { return copies; }
''';

class Ticket {
  var part: Cpp.Part;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.part = self.part}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.part.id); }
  }
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept { return ++t.part.id; }
''';

fn Run() {
  Core.Print(Cpp.Take({.part = Cpp.Part.Part(3)} as Ticket));
  Core.Print(Cpp.Copies());
}
