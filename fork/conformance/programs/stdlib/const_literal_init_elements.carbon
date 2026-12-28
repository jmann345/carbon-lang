// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 20
//
// The two fields have the same type. Copy the named object once and
// initialize the fresh object directly. The scores are independent.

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

alias Row = {.named: Item, .fresh: Item};

fn Run() -> i32 {
  var named: i32 = 0;
  var fresh: i32 = 0;
  var source: Item = {.score = &named};
  var unused row: const Row = {.named = source, .fresh = Make(&fresh)};
  return named * 10 + fresh;
}
