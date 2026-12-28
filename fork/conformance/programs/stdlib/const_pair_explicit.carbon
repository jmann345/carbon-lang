// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: RUN-FAIL the explicit cast to a const tuple makes an extra copy of each fresh element
// EXPECT-EXIT: 20
//
// Both elements come from Make. A copy would add one to the score.

class Item {
  var score: i32*;

  impl as Core.Copy {
    fn Op(self) -> Self {
      ++*self.score;
      return {.score = self.score};
    }
  }
}

fn Make(score: i32*) -> Item {
  *score = *score + 10;
  return {.score = score};
}

fn Run() -> i32 {
  var s: i32 = 0;
  var unused r: const (Item, Item) = (Make(&s), Make(&s)) as const (Item, Item);
  return s;
}
