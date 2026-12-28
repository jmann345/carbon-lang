// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 110
//
// The same literal wraps a pointer adapter and an ordinary class. Both
// factories add ten. Each Token copy adds ten to the result and each
// Item copy adds one. Neither fresh object needs a copy.

fn Add(score: i32*, n: i32) -> i32* {
  *score = *score + n;
  return score;
}

class Token {
  adapt i32*;

  fn Make(score: i32*) -> Self { return Add(score, 10) as Token; }

  impl as Core.Copy {
    fn Op(self) -> Self { return Add(self as i32*, 1) as Token; }
  }
}

class Item {
  var score: i32*;

  fn Make(score: i32*) -> Self { return {.score = Add(score, 10)}; }

  impl as Core.Copy {
    fn Op(self) -> Self {
      ++*self.score;
      return {.score = self.score};
    }
  }
}

fn Build(template T: type) -> i32 {
  var score: i32 = 0;
  var unused row: const {.item: T} = {.item = T.Make(&score)};
  return score;
}

fn Run() -> i32 {
  let a: i32 = Build(Token);
  let b: i32 = Build(Item);
  return a * 10 + b;
}
