// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   7
//   -7
//   2
//   -2
//   -1
//
// A base reference in the arm points into the copied Item. Its
// destructor sees the mutation to 7. The original Item still holds 2.
// Copying just the Header would print 90.

import Core library "io";

base class Header {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(90);
      return {.n = self.n};
    }
  }
}

class Item {
  extend base: Header;
  var extra: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(10 + self.n);
      return {.base = {.n = self.n + 1}, .extra = self.extra};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

choice Box { Entry(item: Item), Missing }

fn Run() {
  var seed: Item = {.base = {.n = 1}, .extra = 5};
  var box: Box = Box.Entry(seed);
  match (box) {
    case var .Entry(h: Header) => {
      h.n += 4;
      Core.Print(h.n);
    }
    default => { Core.Print(91); }
  }
  match (box) {
    case .Entry(item: Item) => { Core.Print(item.n); }
    case .Missing => { Core.Print(92); }
  }
}
