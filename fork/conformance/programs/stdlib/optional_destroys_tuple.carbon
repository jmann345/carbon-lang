// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   0
//
// An Optional destroys the value it holds once, also when the value is a tuple
// or a struct with an element that has a destructor, and an empty one destroys
// nothing (docs/design/optional.md, "Ownership and lifetime").

import Core library "io";

class Tracked {
  var live: i32*;
  impl as Core.Copy {
    fn Op(self) -> Self {
      ++*self.live;
      return {.live = self.live};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { --*self.live; }
  }
}

fn Make(live: i32*) -> Tracked {
  ++*live;
  return {.live = live};
}

fn HoldTuple(live: i32*) {
  var pair: (Tracked, i32) = (Make(live), 1);
  let unused held: Core.Optional((Tracked, i32)) = Core.Optional((Tracked, i32)).Some(pair);
  Core.Print(*live - 1);
}

fn HoldNone() {
  let unused empty: Core.Optional((Tracked, i32)) = Core.Optional((Tracked, i32)).None();
}

fn Run() {
  var live: i32 = 0;
  HoldTuple(&live);
  Core.Print(live);
  HoldNone();
  Core.Print(live);
}
