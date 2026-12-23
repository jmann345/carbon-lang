// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
//
// Differential pair: constant_temporary_identity_diff.diff.cpp does the same in
// C++17. Each evaluation of an expression that makes a temporary makes a new
// object (docs/design/values.md, "Temporary materialization"), also if all of
// them are made from the same constants. Two objects that are alive at the same
// time have two addresses, and what is written to one is not seen in another:
// in one expression, in a loop, in each level of a recursion, and in the arms
// and conditions of control flow. Each object is destroyed once.

import Core library "io";

class Counter {
  var n: i32;
  var step: i32;
  fn Increment(ref self) -> i32 {
    self.n += self.step;
    return self.n;
  }
  fn Address(ref self) -> Counter* { return &self; }
  fn IsLarge(self) -> bool { return self.n > 3; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

class Pair {
  var first: Counter;
  var second: Counter;
}

fn AreSame(a: Counter*, b: Counter*) -> i32 {
  a->n += 100;
  return if a == b then 1 else b->n;
}

fn CountSame(depth: i32, outer: Counter*) -> i32 {
  if (depth == 0) {
    return 0;
  }
  return AreSame(({.n = 1, .step = 2} as Counter).Address(), outer) +
         CountSame(depth - 1, ({.n = 1, .step = 2} as Counter).Address());
}

fn Choose(condition: bool) -> i32 {
  return if condition then ({.n = 5, .step = 1} as Counter).Increment()
         else ({.n = 9, .step = 1} as Counter).Increment();
}

fn Return() -> Counter { return {.n = 6, .step = 1} as Counter; }

fn Run() {
  Core.Print(AreSame(({.n = 1, .step = 2} as Counter).Address(),
                     ({.n = 1, .step = 2} as Counter).Address()));
  Core.Print(AreSame(({.n = 1, .step = 2} as Counter).Address(),
                     ({.n = 7, .step = 2} as Counter).Address()));
  var outer: Counter = {.n = 1, .step = 2};
  Core.Print(CountSame(3, &outer));

  for (i: i32 in Core.Range(3)) {
    Core.Print(({.n = 1, .step = 2} as Counter).Increment() + i * 10);
  }
  var i: i32 = 0;
  while (({.n = 2, .step = 1} as Counter).Increment() + i < 6) {
    i += 1;
  }
  Core.Print(i);

  Core.Print(Choose(true));
  Core.Print(Choose(false));
  if (({.n = 4, .step = 0} as Counter).IsLarge() and
      ({.n = 3, .step = 0} as Counter).IsLarge()) {
    Core.Print(0);
  }

  Core.Print(({.first = {.n = 1, .step = 1}, .second = {.n = 1, .step = 1}}
              as Pair).second.Increment());
  Core.Print(Return().Increment());
  var returned_value: Counter = Return();
  Core.Print(returned_value.Increment());

  // Nothing but the destructor uses these.
  {.n = 20, .step = 1} as Counter;
  let kept: Counter = {.n = 21, .step = 1} as Counter;
  Core.Print(kept.n);
}
