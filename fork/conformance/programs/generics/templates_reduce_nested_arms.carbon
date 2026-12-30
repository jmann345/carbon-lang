// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   -12
//   24
//   -24
//   0
//   25
//   -25
//   13
//   -13
//   1
//   0
//   1
//   0
//
// The outer short circuit can skip the entire reduction. In each evaluated
// element, the chosen owner must live through Check and die before the next
// element. The other arm and the skipped elements never have a live owner.

import Core library "io";

var live: i32 = 0;

class Item {
  var n: i32;
  fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.n);
      live = 0;
    }
  }
}

fn Make(n: i32) -> Item {
  if (live != 0) { Core.Print(-900); }
  live = n;
  return {.n = n};
}

fn Check(n: i32) -> bool {
  Core.Print(if live == n then n else -1);
  return n < 20;
}

fn All[template T: type](x: T, enabled: bool, ... each n: i32) -> bool {
  return enabled and ...and Check(
      if each n < 3 then Make(10 + each n + x).Get()
      else Make(20 + each n + x).Get());
}

fn Any[template T: type](x: T, skip: bool, ... each n: i32) -> bool {
  return skip or ...or Check(
      if each n < 3 then Make(10 + each n + x).Get()
      else Make(20 + each n + x).Get());
}

fn Run() -> i32 {
  Core.Print(if All(1 as i32, true, 1, 3, 2) then 1 else 0);
  Core.Print(if Any(1 as i32, false, 4, 2, 5) then 1 else 0);
  Core.Print(if All(1 as i32, false, 1, 3, 2) then 1 else 0);
  Core.Print(if Any(1 as i32, true, 4, 2, 5) then 1 else 0);
  Core.Print(live);
  return 0;
}
