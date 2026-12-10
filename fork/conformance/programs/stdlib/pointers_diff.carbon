// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: pointer types
// EXPECT-EXIT: 0
//
// Differential pair: pointers_diff.diff.cpp is the equivalent C++17 program.
// Exercises address-of, dereference, pointer swaps, conditional pointer
// selection, pointer aliasing, array-element pointer mutation (in-place sort),
// and class member/method access through `->` over a runtime LCG sequence.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn SwapInts(a: i32*, b: i32*) {
  let tmp: i32 = *a;
  *a = *b;
  *b = tmp;
}

fn SelectPtr(choose_first: bool, a: i32*, b: i32*) -> i32* {
  if (choose_first) {
    return a;
  }
  return b;
}

class Node {
  var left: i32;
  var right: i32;

  fn Mix(ref self, k: i32) -> i32 {
    let next_left: i32 = (self.left + self.right + k) % 10007;
    self.right = (self.right * 2 + self.left + 1) % 10007;
    self.left = next_left;
    return self.left - self.right;
  }
}

fn MutateNode(p: Node*, k: i32) -> i32 {
  p->left += k;
  return p->Mix(k);
}

fn Run() -> i32 {
  var state: i32 = 4999;

  // Fill and sort an array in place via element pointers.
  var nums: array(i32, 8) = (0, 0, 0, 0, 0, 0, 0, 0);
  for (i: i32 in Core.Range(8)) {
    state = StepSeed(state);
    nums[i] = (state % 503) - 250;
  }

  var i: i32 = 0;
  while (i < 8) {
    var j: i32 = i + 1;
    while (j < 8) {
      if (nums[j] < nums[i]) {
        SwapInts(&nums[i], &nums[j]);
      }
      ++j;
    }
    ++i;
  }
  for (v: i32 in nums) {
    Core.Print(v);
  }

  // Pointer aliasing and conditional pointer selection.
  var x: i32 = 10;
  var y: i32 = 25;
  let px_alias: i32* = &x;
  var step: i32 = 0;
  while (step < 12) {
    state = StepSeed(state);
    let target: i32* = SelectPtr(state % 2 == 0, &x, &y);
    *target += (state % 19) + 1;
    if (step % 3 == 0) {
      *px_alias -= 2;
    }
    ++step;
  }
  Core.Print(x);
  Core.Print(y);

  // Pointer to class with `->` field mutation and method dispatch.
  var node: Node = {.left = 7, .right = 13};
  let np: Node* = &node;
  var acc: i32 = 0;
  var k: i32 = 0;
  while (k < 10) {
    state = StepSeed(state);
    acc += MutateNode(np, state % 31);
    ++k;
  }
  Core.Print(np->left);
  Core.Print(np->right);
  Core.Print(acc);
  return 0;
}
