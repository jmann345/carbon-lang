// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//   8
//   -7
//
// The methods on either side of Read return small records. Read borrows
// its argument. Its destructor must run just once after the three calls.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Result { var id: i32; var padding: i64; }
class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

base class Mid {
  extend base: Cpp.Root;
  virtual fn First(unused self, n: i32) -> Result {
    return {.id = n + 1, .padding = 0};
  }
  virtual fn Read(unused self, t: Ticket) -> i32 { return t.id; }
  virtual fn Last(unused self, n: i32) -> Result {
    return {.id = n + 3, .padding = 0};
  }
}

fn Call(p: Mid*) {
  var source: Ticket = {.id = 7};
  Core.Print(p->First(5).id);
  Core.Print(p->Read(source));
  Core.Print(p->Last(5).id);
}

fn Run() {
  var m: Mid = {.base = Cpp.Root.Root()};
  Call(&m);
}
