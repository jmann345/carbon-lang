// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the address of a temporary that a `musteval` function returns is that of a read-only copy, which all temporaries with the same value share
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//
// Two temporary objects that are alive at the same time have two addresses,
// also if they are made from the same constants. A `musteval` function, which is
// evaluated by the compiler, can return the address of its `ref self` object. It
// is the address of the object, as from a function that is called at run time.

import Core library "io";

class Counter {
  var n: i32;
  fn Address(ref self) -> Counter* { return &self; }
  musteval fn ConstantAddress(ref self) -> Counter* { return &self; }
}

fn AreSame(a: Counter*, b: Counter*) -> i32 {
  return if a == b then 1 else 0;
}

fn Run() {
  Core.Print(AreSame(({.n = 5} as Counter).Address(),
                     ({.n = 5} as Counter).Address()));
  Core.Print(AreSame(({.n = 5} as Counter).ConstantAddress(),
                     ({.n = 5} as Counter).ConstantAddress()));
}
