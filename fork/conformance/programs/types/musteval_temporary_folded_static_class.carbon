// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH two receivers share one address when returned alongside a constant class value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   13
//   21
//
// Fixed is already constant when the caller's body is checked. Its result
// still needs the class field's destination in each projected initializer.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

class Tag { var lo: i32; var hi: i32; }
class Label { var tag: Tag; var p: Item*; }

eval fn Fixed() -> Tag { return {.lo = 13, .hi = 21}; }

musteval fn Make(p: Item*) -> Label { return {.tag = Fixed(), .p = p}; }

fn Show(a: Label, b: Label) {
  Core.Print(if a.p == b.p then 1 else 0);
  Core.Print(a.tag.lo);
  Core.Print(b.tag.hi);
}

fn Run() {
  Show(Make(({.n = 8} as Item).Address()),
       Make(({.n = 8} as Item).Address()));
}
