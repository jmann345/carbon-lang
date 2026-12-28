// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -2
//   20
//   -1
//   2
//   30
//   50
//   80
//   92
//   95
//   1
//   0
//   0
//   1
//
// `...and` stops at the first element whose operand is false and `...or` at the
// first that is true, so `Check` prints only the elements it is called for;
// over no elements they are `true` and `false` (docs/design/variadics.md,
// "Execution Semantics"). `...and` can be an operand of `and`, and it works
// over a pack of different types.

import Core library "io";

fn Check(n: i32) -> bool { Core.Print(n); return n > 0; }

fn All(... each n: i32) -> bool { return ...and Check(each n); }
fn Any(... each n: i32) -> bool { return ...or Check(each n); }
fn Both(x: bool, ... each n: i32) -> bool { return x and ...and each n > 0; }

interface Pos { fn IsPos(self) -> bool; }
impl i32 as Pos { fn IsPos(self) -> bool { return self > 0; } }
impl i64 as Pos { fn IsPos(self) -> bool { return self > 0; } }
class Neg { var v: i32; }
impl Neg as Pos { fn IsPos(self) -> bool { return false; } }

fn AllPos[... each T: Pos](... each x: each T) -> bool {
  return ...and each x.IsPos();
}
fn AnyPos[... each T: Pos](... each x: each T) -> bool {
  return ...or each x.IsPos();
}

fn Run() -> i32 {
  Core.Print(if All(1, -2, 3) then 10 else 20);
  Core.Print(if Any(-1, 2, 3) then 30 else 40);
  Core.Print(if All() then 50 else 60);
  Core.Print(if Any() then 70 else 80);
  Core.Print(if Both(true, 5, 6) then 92 else 93);
  Core.Print(if Both(false, 5, 6) then 94 else 95);
  let n: Neg = {.v = 1};
  Core.Print(if AllPos(1 as i32, 2 as i64) then 1 else 0);
  Core.Print(if AllPos(1 as i32, n) then 1 else 0);
  Core.Print(if AnyPos(n, -3 as i64) then 1 else 0);
  Core.Print(if AnyPos(n, 3 as i64) then 1 else 0);
  return 0;
}
