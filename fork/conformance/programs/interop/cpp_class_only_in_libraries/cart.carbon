// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "cart";

import Cpp;
import library "make";
import library "price";

// This library does not declare the C++ class either.
class Cart(T: type) {
  var item: T*;
  var count: i32;
}

fn Add[T: type](item: T*, count: i32) -> Cart(T) {
  return {.item = item, .count = count};
}

fn PriceOfOne() -> i32 { return PriceOf(Make()); }
