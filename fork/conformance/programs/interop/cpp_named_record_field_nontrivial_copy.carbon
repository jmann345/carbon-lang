// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   14
//   1
//   3
//   114
//   217
//
// A named source needs a separate object. Ticket's copy operation copies
// its Part, whose C++ copy constructor adds 10. Take increments only the
// copy. The two destructors add 114 for the parameter and 103 for the source.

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

var observed: i32 = 0;

class Ticket {
  var part: Cpp.Part;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.part = self.part}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { observed += 100 + self.part.id; }
  }
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept { return ++t.part.id; }
''';

fn Exercise() {
  var kept: Ticket = {.part = Cpp.Part.Part(3)};
  let before: i32 = Cpp.Copies();
  let result: i32 = Cpp.Take(kept);
  Core.Print(result);
  Core.Print(Cpp.Copies() - before);
  Core.Print(kept.part.id);
  Core.Print(observed);
}

fn Run() {
  Exercise();
  Core.Print(observed);
}
