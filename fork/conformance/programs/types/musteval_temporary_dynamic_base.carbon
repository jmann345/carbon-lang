// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH two temporaries that a `musteval fn` returns from equal values have the same address
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// `musteval_temporary_base` with a virtual function in the base class: each call
// has a temporary of its own, so the pointers to them differ.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

base class B { var p: Item*; virtual fn V(unused self) {} }
class D { extend base: B; var q: i32; }

musteval fn Mk(p: Item*) -> D { return {.base = {.p = p}, .q = 1}; }

fn Show(d: D, e: D) {
  Core.Print(if d.p == e.p then 1 else 0);
}

fn Run() {
  Show(Mk(({.n = 8} as Item).Address()), Mk(({.n = 8} as Item).Address()));
}
