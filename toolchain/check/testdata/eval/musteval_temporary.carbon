// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE

// --- calls.carbon

library "[[@TEST_NAME]]";

class Item {
  var n: i32;

  musteval fn Address(ref self) -> Item* { return &self; }

  musteval fn Select(ref self, other: Item*, first: bool) -> Item* {
    if (first) { return &self; }
    return other;
  }

  musteval fn Pair(ref self) -> (Item*, i32) { return (&self, 7); }
}

fn Use(unused selected: Item*, unused pair: (Item*, i32)) {}

fn Test() {
  // The temporaries have equal values. Select uses the second object's
  // address, and Pair combines the third object's address with a constant.
  //@dump-sem-ir-begin
  Use(({.n = 5} as Item).Select(({.n = 5} as Item).Address(), false),
      ({.n = 5} as Item).Pair());
  //@dump-sem-ir-end
}
