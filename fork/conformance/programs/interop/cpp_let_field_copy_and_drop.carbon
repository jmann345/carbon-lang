// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the wrapper copies the changed field without calling Core.Copy and destroys the parameter before the let scope ends
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1003
//   2003
//   17
//   1
//   4
//   -17
//   -4
//   2
//
// Copy.Op reads 3 before Advance changes the source to 4. The Part
// constructor contributes 10, and Take adds 4. The let keeps the
// private parameter alive through the prints in Exercise.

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

var drops: i32 = 0;

class Ticket {
  var part: Cpp.Part;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(1000 + self.part.id);
      return {.part = self.part};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.part.id);
      drops += 1;
    }
  }
}

inline Cpp '''c++
int Take(Carbon::Ticket t, int n) noexcept {
  t.part.id += n;
  return t.part.id;
}
''';

fn Advance(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.part.id);
  t.part.id += 1;
  return t.part.id;
}

fn Exercise() {
  var kept: Ticket = {.part = Cpp.Part.Part(3)};
  let before: i32 = Cpp.Copies();
  let result: i32 = Cpp.Take(kept, Advance(ref kept));
  Core.Print(result);
  Core.Print(Cpp.Copies() - before);
  Core.Print(kept.part.id);
}

fn Run() {
  Exercise();
  Core.Print(drops);
}
